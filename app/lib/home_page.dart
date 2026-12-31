import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'calc.dart';
import 'format.dart';
import 'result_page.dart';
import 'store.dart';
import 'widgets.dart';

/// Pages are see-through, so the old one fades out while the new one comes in.
Route<void> fadeRoute(Widget page) => PageRouteBuilder(
  pageBuilder: (_, _, _) => page,
  transitionDuration: const Duration(milliseconds: 420),
  reverseTransitionDuration: const Duration(milliseconds: 300),
  transitionsBuilder: (_, enter, leave, child) => FadeTransition(
    opacity: CurvedAnimation(parent: ReverseAnimation(leave), curve: const Interval(.5, 1)),
    child: FadeTransition(opacity: CurvedAnimation(parent: enter, curve: const Interval(.4, 1)), child: child),
  ),
);

/// Keeps lines readable on tablets and in landscape.
double sideGutter(BuildContext context) {
  final width = MediaQuery.sizeOf(context).width;
  return width > 640 ? (width - 600) / 2 : 18;
}

class BottomBar extends StatelessWidget {
  const BottomBar({super.key, required this.total, required this.action});
  final int total;
  final Widget action;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: C.ink,
    child: SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: sideGutter(context), vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('মোট খরচ', style: TextStyle(color: Colors.white, fontSize: 14, height: 1.2)),
                  Money(total, style: heavy.copyWith(color: Colors.white, fontSize: 24, height: 1.25)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            action,
          ],
        ),
      ),
    ),
  );
}

class HomePage extends StatefulWidget {
  const HomePage(this.store, {super.key});
  final Store store;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final _trip = TextEditingController(text: store.trip);
  final _name = TextEditingController();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  final _nameFocus = FocusNode();
  final _amountFocus = FocusNode();
  final _formKey = GlobalKey();
  String? _payer;
  Expense? _editing;
  String? _fresh; // the row just added, so only that one animates

  Store get store => widget.store;

  @override
  void initState() {
    super.initState();
    store.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    store.removeListener(_refresh);
    for (final c in [_trip, _name, _amount, _note]) {
      c.dispose();
    }
    _nameFocus.dispose();
    _amountFocus.dispose();
    super.dispose();
  }

  void _say(String text, {VoidCallback? undo}) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          duration: Duration(seconds: undo == null ? 3 : 6),
          persist: false,
          action: undo == null ? null : SnackBarAction(label: 'ফিরিয়ে আনুন', onPressed: undo),
        ),
      );
  }

  void _reject(FocusNode field, String text) {
    HapticFeedback.mediumImpact();
    field.requestFocus();
    _say(text);
  }

  void _undoable(String text, VoidCallback change) {
    final before = store.snapshot;
    _stopEditing();
    change();
    _trip.text = store.trip;
    _say(text, undo: () {
      store.undoTo(before);
      _trip.text = store.trip;
    });
  }

  void _stopEditing() {
    if (_editing == null) return;
    setState(() => _editing = null);
    _amount.clear();
    _note.clear();
  }

  void _addMember() {
    final name = _name.text.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (name.isEmpty) return _reject(_nameFocus, 'বন্ধুর নাম লিখুন');
    if (store.hasMember(name)) return _reject(_nameFocus, 'এই নামে একজন আছে, একটু আলাদা নাম দিন');
    HapticFeedback.lightImpact();
    store.addMember(name);
    _name.clear();
    _nameFocus.requestFocus();
  }

  void _removeMember(Member m) {
    final count = store.expenses.where((e) => e.by == m.id).length;
    _undoable(
      count > 0 ? '${m.name} ও তার ${bangla(count)}টি খরচ বাদ গেছে' : '${m.name} বাদ গেছে',
      () => store.removeMember(m),
    );
  }

  String? get _currentPayer =>
      store.members.any((m) => m.id == _payer) ? _payer : store.members.firstOrNull?.id;

  void _saveExpense() {
    final by = _currentPayer;
    if (by == null) return _reject(_nameFocus, 'আগে বন্ধুদের নাম যোগ করুন');
    final amount = parseAmount(_amount.text);
    if (amount == null) return _reject(_amountFocus, 'টাকার পরিমাণ ঠিক করে লিখুন, যেমন ২৫০');
    HapticFeedback.lightImpact();
    final id = _editing?.id;
    _editing = null;
    store.putExpense(id: id, by: by, amount: amount, note: _note.text.trim());
    setState(() => _fresh = id ?? store.expenses.last.id);
    _amount.clear();
    _note.clear();
    FocusManager.instance.primaryFocus?.unfocus();
    _say('${taka(amount)} ${id == null ? 'যোগ' : 'সেভ'} হয়েছে');
  }

  void _edit(Expense e) {
    setState(() {
      _editing = e;
      _payer = e.by;
    });
    _amount.text = e.amount % 100 == 0 ? '${e.amount ~/ 100}' : (e.amount / 100).toStringAsFixed(2);
    _note.text = e.note;
    final form = _formKey.currentContext;
    if (form != null) {
      Scrollable.ensureVisible(form, duration: const Duration(milliseconds: 400), curve: Curves.easeOutCubic);
    }
  }

  void _calculate() {
    if (store.members.length < 2) return _reject(_nameFocus, 'অন্তত দুজনের নাম লাগবে');
    if (store.expenses.isEmpty) return _reject(_amountFocus, 'আগে একটা খরচ যোগ করুন');
    HapticFeedback.mediumImpact();
    _stopEditing();
    FocusManager.instance.primaryFocus?.unfocus();
    ScaffoldMessenger.of(context).clearSnackBars();
    Navigator.of(context).push(fadeRoute(ResultPage(store)));
  }

  @override
  Widget build(BuildContext context) {
    final side = sideGutter(context);
    final expenses = store.expenses;
    return Scaffold(
      bottomNavigationBar: BottomBar(
        total: store.result.total,
        action: Btn('হিসাব করুন', _calculate, color: C.pay),
      ),
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(side, 6, side, 20),
              // kept as one piece, so the form is always there to scroll to
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _header(),
                    const SizedBox(height: 6),
                    Rise(
                      child: Text('ট্যুর শেষে হিসাব নিয়ে আর ঝামেলা নয়', style: heavy.copyWith(fontSize: 33, height: 1.2)),
                    ),
                    const SizedBox(height: 18),
                    Rise(order: 1, child: _stats()),
                    const SizedBox(height: 14),
                    Rise(order: 2, child: Glass(child: _members())),
                    const SizedBox(height: 14),
                    Rise(order: 3, child: Glass(key: _formKey, child: _form())),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: side),
              sliver: DecoratedSliver(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
                ),
                sliver: SliverPadding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 6, 16),
                  sliver: SliverMainAxisGroup(
                    slivers: [
                      SliverToBoxAdapter(child: _sheetTop()),
                      SliverList.builder(
                        itemCount: expenses.length,
                        itemBuilder: (_, i) => _row(expenses[expenses.length - 1 - i]),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(side, 0, side, 110),
              sliver: const SliverToBoxAdapter(child: TornEdge()),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header() => Row(
    children: [
      Expanded(child: Text('Same Sheet', style: heavy.copyWith(fontSize: 21))),
      TextButton(
        onPressed: () {
          _undoable('নতুন শিট তৈরি', store.newTrip);
          _nameFocus.requestFocus();
        },
        style: TextButton.styleFrom(
          foregroundColor: C.ink,
          minimumSize: const Size(48, 48),
          textStyle: semi.copyWith(fontFamily: 'Anek', fontSize: 17),
        ),
        child: const Text('নতুন ট্যুর'),
      ),
    ],
  );

  Widget _stats() {
    Widget stat(String label, Widget value) => Expanded(
      child: Glass(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [Text(label, style: const TextStyle(fontSize: 15)), value],
        ),
      ),
    );
    final style = heavy.copyWith(fontSize: 25, height: 1.35);
    return Row(
      children: [
        stat('প্রত্যেকের ভাগে', Money(store.result.average, style: style)),
        const SizedBox(width: 12),
        stat(
          'বেশি দিয়েছে',
          Text(store.result.top?.member.name ?? 'কেউ না', maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
        ),
      ],
    );
  }

  Widget _members() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('কারা যাচ্ছে', style: heavy.copyWith(fontSize: 20)),
      const SizedBox(height: 10),
      if (store.members.isNotEmpty) ...[
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (i, m) in store.members.indexed)
              Rise(
                key: ValueKey(m.id),
                from: 10,
                child: Container(
                  padding: const EdgeInsets.only(left: 6),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Avatar(m.name, i),
                      const SizedBox(width: 8),
                      Flexible(child: Text(m.name, style: semi, maxLines: 1, overflow: TextOverflow.ellipsis)),
                      IconButton(
                        onPressed: () => _removeMember(m),
                        icon: const Icon(Icons.close_rounded, size: 19, color: C.soft),
                        tooltip: '${m.name}-কে বাদ দিন',
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
      ],
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: _name,
              focusNode: _nameFocus,
              inputFormatters: [LengthLimitingTextInputFormatter(24)],
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              onEditingComplete: _addMember,
              decoration: const InputDecoration(hintText: 'বন্ধুর নাম'),
            ),
          ),
          const SizedBox(width: 8),
          Btn('যোগ করুন', _addMember),
        ],
      ),
    ],
  );

  Widget _form() {
    final payer = _currentPayer;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(_editing == null ? 'কে কত খরচ করল' : 'খরচটা ঠিক করুন', style: heavy.copyWith(fontSize: 20)),
        const SizedBox(height: 8),
        const Text('কে দিয়েছে', style: TextStyle(fontSize: 15)),
        const SizedBox(height: 6),
        if (store.members.isEmpty)
          const Text('আগে উপরে বন্ধু যোগ করুন', style: small)
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final (i, m) in store.members.indexed)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _PayerChip(
                      member: m,
                      index: i,
                      selected: m.id == payer,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _payer = m.id);
                      },
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        TextField(
          controller: _amount,
          focusNode: _amountFocus,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.next,
          style: heavy.copyWith(fontSize: 22),
          decoration: const InputDecoration(hintText: '৳ কত টাকা'),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _note,
          inputFormatters: [LengthLimitingTextInputFormatter(40)],
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _saveExpense(),
          decoration: const InputDecoration(hintText: 'কিসের জন্য, যেমন: নাস্তা'),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: Btn(_editing == null ? 'খরচ যোগ করুন' : 'সেভ করুন', _saveExpense)),
            if (_editing != null) ...[
              const SizedBox(width: 8),
              Btn('বাতিল', _stopEditing, color: Colors.white, ink: C.ink),
            ],
          ],
        ),
      ],
    );
  }

  Widget _sheetTop() {
    final count = '${bangla(store.members.length)} জন, ${bangla(store.expenses.length)}টি খরচ';
    return Padding(
      padding: const EdgeInsets.only(right: 12, bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _trip,
            onChanged: store.rename,
            inputFormatters: [LengthLimitingTextInputFormatter(40)],
            textInputAction: TextInputAction.done,
            style: heavy.copyWith(fontSize: 25),
            decoration: const InputDecoration(
              hintText: 'ট্যুরের নাম দিন',
              isDense: true,
              contentPadding: EdgeInsets.symmetric(vertical: 4),
              enabledBorder: InputBorder.none,
              focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: C.ink, width: 2)),
              suffixIcon: Icon(Icons.edit_outlined, size: 19, color: C.soft),
            ),
          ),
          Text(store.sample ? '$count (নমুনা হিসাব)' : count, style: small.copyWith(fontSize: 16)),
          if (store.expenses.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                store.members.length < 2
                    ? 'এখনো কোনো খরচ নেই। আগে বন্ধুদের নাম যোগ করুন, তারপর কে কত দিয়েছে লিখুন।'
                    : 'এখনো কোনো খরচ নেই। কে কত দিয়েছে লিখুন, এখানে জমা হবে।',
                style: const TextStyle(color: C.soft),
              ),
            ),
        ],
      ),
    );
  }

  Widget _row(Expense e) {
    final m = store.member(e.by);
    final row = Container(
      decoration: BoxDecoration(
        color: e.id == _editing?.id ? const Color(0xFFFFF3CF) : null,
        border: const Border(top: BorderSide(color: C.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Pressable(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _edit(e),
                child: Semantics(
                  button: true,
                  hint: 'ঠিক করতে চাপুন',
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: [
                        Avatar(m.name, store.indexOf(m)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(e.note.isEmpty ? 'খরচ' : e.note, style: semi.copyWith(height: 1.3)),
                              Text('${m.name} দিয়েছে', style: small),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .3),
                          child: FittedBox(fit: BoxFit.scaleDown, child: Text(taka(e.amount), style: semi.copyWith(fontSize: 18))),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            onPressed: () => _undoable('খরচটা মুছে গেছে', () => store.removeExpense(e)),
            icon: const Icon(Icons.close_rounded, size: 19, color: C.soft),
            tooltip: 'মুছুন',
          ),
        ],
      ),
    );
    return KeyedSubtree(
      key: ValueKey(e.id),
      child: e.id == _fresh ? Rise(from: -14, child: row) : row,
    );
  }
}

class _PayerChip extends StatelessWidget {
  const _PayerChip({required this.member, required this.index, required this.selected, required this.onTap});
  final Member member;
  final int index;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Pressable(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          padding: const EdgeInsets.fromLTRB(7, 7, 14, 7),
          decoration: BoxDecoration(
            color: selected ? C.ink : Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Avatar(member.name, index),
              const SizedBox(width: 8),
              Text(member.name, style: semi.copyWith(color: selected ? Colors.white : C.ink)),
            ],
          ),
        ),
      ),
    ),
  );
}
