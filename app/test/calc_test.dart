import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:same_sheet/calc.dart';
import 'package:same_sheet/format.dart';
import 'package:same_sheet/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

List<Member> friends(int n) => [for (var i = 0; i < n; i++) Member('$i', 'M$i')];

void main() {
  test('20, 10, 5 and 100 taka between four friends', () {
    final r = calculate(friends(4), [
      for (final (i, t) in [20, 10, 5, 100].indexed) Expense('$i', '$i', t * 100, ''),
    ]);
    expect(r.average, 3375);
    expect([for (final p in r.people) p.due], [1375, 2375, 2875, -6625]);
    expect([for (final t in r.transfers) (t.from.name, t.to.name, t.amount)], [
      ('M2', 'M3', 2875),
      ('M1', 'M3', 2375),
      ('M0', 'M3', 1375),
    ]);
  });

  test('random trips always settle to zero in at most n - 1 transfers', () {
    final rnd = Random(7);
    for (var round = 0; round < 500; round++) {
      final n = 2 + rnd.nextInt(12);
      final r = calculate(friends(n), [
        for (var i = 0; i < 20; i++) Expense('$i', '${rnd.nextInt(n)}', 1 + rnd.nextInt(1000000), ''),
      ]);
      final left = {for (final p in r.people) p.member.id: p.due};
      for (final t in r.transfers) {
        left[t.from.id] = left[t.from.id]! - t.amount;
        left[t.to.id] = left[t.to.id]! + t.amount;
      }
      expect(left.values.every((v) => v == 0), isTrue);
      expect(r.transfers.length, lessThan(n));
    }
  });

  test('nothing to split', () {
    expect(calculate([], []).people, isEmpty);
    expect(calculate(friends(2), []).transfers, isEmpty);
  });

  test('money text', () {
    expect(taka(12345650), '৳১,২৩,৪৫৬.৫০');
    expect(taka(1482720820), '৳১,৪৮,২৭,২০৮.২০');
    expect(taka(100000), '৳১,০০০');
    expect(taka(99905), '৳৯৯৯.০৫');
    expect(parseAmount('১,২৫০.৫০'), 125050);
    expect(parseAmount('1250.5'), 125050);
    expect(parseAmount('.5'), 50);
    for (final bad in ['', '0', '-5', 'abc', '1.234', '.', '1e5', '1.2.3']) {
      expect(parseAmount(bad), isNull, reason: bad);
    }
  });

  test('the trip is still there after a restart, and undo works', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final a = Store(prefs)..newTrip();
    a.addMember('রাফি');
    a.putExpense(by: a.members.first.id, amount: 5000, note: 'চা');
    a.rename('নতুন');
    final before = a.snapshot;
    a.removeMember(a.members.first);
    expect(Store(prefs).expenses, isEmpty);
    a.undoTo(before);
    final b = Store(prefs);
    expect((b.trip, b.members.single.name, b.result.total, b.sample), ('নতুন', 'রাফি', 5000, false));
  });
}
