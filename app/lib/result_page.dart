import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'calc.dart';
import 'files.dart';
import 'format.dart';
import 'home_page.dart';
import 'notice_pdf.dart';
import 'store.dart';
import 'widgets.dart';

class ResultPage extends StatefulWidget {
  const ResultPage(this.store, {super.key});
  final Store store;

  @override
  State<ResultPage> createState() => _ResultPageState();
}

class _ResultPageState extends State<ResultPage> {
  bool _busy = false;
  Store get store => widget.store;
  Result get r => store.result;

  void _say(String text, {String? label, VoidCallback? onTap}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          duration: Duration(seconds: label == null ? 3 : 7),
          persist: false,
          action: label == null ? null : SnackBarAction(label: label, onPressed: onTap!),
        ),
      );
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: summary(store.trip, r)));
    HapticFeedback.lightImpact();
    _say('হিসাব কপি হয়েছে, এখন চ্যাটে পেস্ট করুন');
  }

  /// Makes the PDF with the buttons locked, so a double tap does not make two.
  Future<void> _withPdf(Future<void> Function(String name, Uint8List bytes) use) async {
    setState(() => _busy = true);
    try {
      final title = store.trip.trim().isEmpty ? 'আমাদের ট্যুর' : store.trip.trim();
      final name = title.replaceAll(RegExp(r'[\\/:*?"<>|]'), ' ').trim();
      final bytes = await noticePdf(title, DateTime.now(), r, store.expenses);
      await use('${name.isEmpty ? 'same-sheet' : name}.pdf', bytes);
    } catch (e) {
      debugPrint('PDF failed: $e');
      _say('PDF তৈরি করা গেল না, আবার চেষ্টা করুন');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save(String name, Uint8List bytes) async {
    final uri = await saveToDownloads(name, bytes);
    if (uri == null) return sharePdf(name, bytes);
    _say('PDF ফোনের Download ফোল্ডারে আছে', label: 'খুলুন', onTap: () async {
      if (!await openPdf(uri)) _say('PDF খোলার কোনো অ্যাপ ফোনে নেই');
    });
  }

  @override
  Widget build(BuildContext context) {
    final side = sideGutter(context);
    final still = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      bottomNavigationBar: BottomBar(
        total: r.total,
        action: Btn('খরচের তালিকা', () => Navigator.of(context).pop(), color: Colors.white, ink: C.ink),
      ),
      body: Stack(
        children: [
          SafeArea(
            bottom: false,
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(side, 16, side, 110),
              // the paper rolls out from the top
              child: TweenAnimationBuilder(
                tween: Tween(begin: still ? 1.0 : 0.0, end: 1.0),
                duration: const Duration(milliseconds: 1100),
                curve: const Interval(.15, 1, curve: Curves.easeOutCubic),
                builder: (_, t, child) =>
                    ClipRect(child: Align(alignment: Alignment.bottomCenter, heightFactor: t, child: child)),
                child: RepaintBoundary(child: Column(children: [_paper(), const TornEdge()])),
              ),
            ),
          ),
          const Positioned.fill(child: Confetti()),
        ],
      ),
    );
  }

  Widget _paper() {
    final title = heavy.copyWith(fontSize: 19);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(store.trip.trim().isEmpty ? 'আমাদের ট্যুর' : store.trip, style: heavy.copyWith(fontSize: 26, height: 1.3)),
          Text('${bangla(r.people.length)} জন, ${bangla(store.expenses.length)}টি খরচ', style: small.copyWith(fontSize: 16)),
          const SizedBox(height: 12),
          const Text('প্রত্যেকের ভাগে'),
          Money(r.average, fromZero: true, style: heavy.copyWith(fontSize: 50, height: 1.15)),
          const SizedBox(height: 18),
          Text('কে বেশি, কে কম দিয়েছে', style: title),
          for (final (i, p) in r.people.indexed) ...[const SizedBox(height: 10), _person(p, i)],
          const SizedBox(height: 22),
          Text('কে কাকে দেবে', style: title),
          if (r.transfers.isEmpty)
            const Padding(padding: EdgeInsets.only(top: 6), child: Text('সবাই সমান দিয়েছে, কাউকে কিছু দিতে হবে না।')),
          for (final t in r.transfers) ...[const SizedBox(height: 10), _transfer(t)],
          const SizedBox(height: 22),
          SizedBox(width: double.infinity, child: Btn('টেক্সট কপি করুন', _copy, icon: Icons.copy_rounded)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Btn('PDF ডাউনলোড', _busy ? null : () => _withPdf(_save), color: C.pay, icon: Icons.download_rounded),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Btn('PDF শেয়ার', _busy ? null : () => _withPdf(sharePdf), color: C.get, icon: Icons.share_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _person(Person p, int i) => Glass(
    padding: const EdgeInsets.all(14),
    color: p.due > 0 ? C.payBox : p.due < 0 ? C.getBox : const Color(0xFFFDFAF3),
    border: p.due > 0 ? const Color(0xFFFBD3DF) : p.due < 0 ? const Color(0xFFC4E6DD) : C.line,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Avatar(p.member.name, i),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.member.name, style: semi.copyWith(height: 1.25)),
                  FittedBox(fit: BoxFit.scaleDown, child: Text('দিয়েছে ${taka(p.paid)}', style: small)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(dueText(p.due), style: heavy.copyWith(fontSize: 19, color: C.due(p.due))),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TweenAnimationBuilder(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: Duration(milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 1300 + i * 120),
          curve: const Interval(.35, 1, curve: Curves.easeOutCubic),
          builder: (_, t, _) => CustomPaint(size: const Size(double.infinity, 12), painter: _BarPainter(p, r.scale, t)),
        ),
      ],
    ),
  );

  Widget _transfer(Transfer t) => Glass(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    color: const Color(0xFFFDFAF3),
    border: C.line,
    child: Row(
      children: [
        Expanded(
          flex: 3,
          child: Text.rich(
            TextSpan(
              style: semi,
              children: [
                TextSpan(text: t.from.name),
                const WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Icon(Icons.arrow_forward_rounded, size: 20, color: C.pay, semanticLabel: 'দেবে'),
                  ),
                ),
                TextSpan(text: t.to.name),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 2,
          child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: Text(taka(t.amount), style: heavy.copyWith(fontSize: 20))),
        ),
      ],
    ),
  );
}

/// Yellow up to the fair share, then green for extra paid or pink for what is missing.
class _BarPainter extends CustomPainter {
  const _BarPainter(this.p, this.scale, this.t);
  final Person p;
  final int scale;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(5)));
    void bar(double to, Color color) =>
        canvas.drawRect(Rect.fromLTWH(0, 0, size.width * to * t, size.height), Paint()..color = color);
    canvas.drawColor(const Color(0xFFEFE9DF), BlendMode.src);
    final even = (p.due > 0 ? p.paid : p.share) / scale;
    if (p.due != 0) bar(even + p.due.abs() / scale, p.due < 0 ? C.get : const Color(0xFFF3A6BD));
    bar(even, C.sun);
  }

  @override
  bool shouldRepaint(_BarPainter old) => old.t != t || old.p != p || old.scale != scale;
}
