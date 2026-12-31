import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'calc.dart';

typedef Snapshot = ({String trip, List<Member> members, List<Expense> expenses, bool sample});

/// The one open trip. Every change is saved on the phone straight away.
class Store extends ChangeNotifier {
  Store(this._prefs) {
    try {
      final j = jsonDecode(_prefs.getString(_key)!) as Map<String, dynamic>;
      trip = j['trip'] as String;
      sample = j['sample'] as bool;
      members = [for (final m in j['members'] as List) Member.fromJson(m as Map<String, dynamic>)];
      expenses = [for (final e in j['expenses'] as List) Expense.fromJson(e as Map<String, dynamic>)];
    } catch (_) {
      _restore(_sample); // first start, or unreadable data
    }
    _update();
  }

  static const _key = 'trip';
  static const Snapshot _sample = (
    trip: 'সাজেক ট্যুর',
    sample: true,
    members: [Member('a', 'রাফি'), Member('b', 'নাবিলা'), Member('c', 'তানভীর'), Member('d', 'মিম')],
    expenses: [
      Expense('1', 'a', 320000, 'বাস ভাড়া'),
      Expense('2', 'b', 500000, 'রিসোর্ট'),
      Expense('3', 'd', 235000, 'চান্দের গাড়ি'),
      Expense('4', 'c', 145000, 'দুপুরের খাবার'),
      Expense('5', 'c', 40000, 'চা-নাস্তা'),
    ],
  );

  final SharedPreferences _prefs;
  String trip = '';
  bool sample = false;
  List<Member> members = [];
  List<Expense> expenses = [];
  late Result result;
  late Map<String, Member> _byId;

  Member member(String id) => _byId[id]!;
  int indexOf(Member m) => members.indexWhere((x) => x.id == m.id);

  /// Lists are replaced, never changed in place, so a snapshot stays valid.
  Snapshot get snapshot => (trip: trip, members: members, expenses: expenses, sample: sample);

  void _restore(Snapshot s) {
    trip = s.trip;
    members = s.members;
    expenses = s.expenses;
    sample = s.sample;
  }

  void _update() {
    _byId = {for (final m in members) m.id: m};
    result = calculate(members, expenses);
  }

  void _changed() {
    _update();
    _save();
    notifyListeners();
  }

  void _save() => _prefs.setString(
    _key,
    jsonEncode({'trip': trip, 'sample': sample, 'members': members, 'expenses': expenses}),
  );

  // the counter keeps ids apart when the clock has not moved between two of them
  static int _count = 0;
  static String _newId() => '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-${_count++}';

  void undoTo(Snapshot s) {
    _restore(s);
    _changed();
  }

  void rename(String name) {
    trip = name;
    _save();
  }

  bool hasMember(String name) => members.any((m) => m.name.toLowerCase() == name.toLowerCase());

  void addMember(String name) {
    members = [...members, Member(_newId(), name)];
    sample = false;
    _changed();
  }

  void removeMember(Member m) {
    members = [for (final x in members) if (x.id != m.id) x];
    expenses = [for (final e in expenses) if (e.by != m.id) e];
    _changed();
  }

  /// Adds an expense, or replaces the one with [id].
  void putExpense({String? id, required String by, required int amount, required String note}) {
    final entry = Expense(id ?? _newId(), by, amount, note);
    expenses = id == null
        ? [...expenses, entry]
        : [for (final e in expenses) e.id == id ? entry : e];
    sample = false;
    _changed();
  }

  void removeExpense(Expense x) {
    expenses = [for (final e in expenses) if (e.id != x.id) e];
    _changed();
  }

  void newTrip() {
    _restore((trip: '', members: const [], expenses: const [], sample: false));
    _changed();
  }
}
