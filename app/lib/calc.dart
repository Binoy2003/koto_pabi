// All money is in integer poisha (1 taka = 100), so nothing is lost to rounding.
import 'dart:math';

class Member {
  const Member(this.id, this.name);
  final String id;
  final String name;

  Map<String, dynamic> toJson() => {'id': id, 'name': name};
  factory Member.fromJson(Map<String, dynamic> j) =>
      Member(j['id'] as String, j['name'] as String);
}

class Expense {
  const Expense(this.id, this.by, this.amount, this.note);
  final String id;
  final String by;
  final int amount;
  final String note;

  Map<String, dynamic> toJson() => {'id': id, 'by': by, 'amount': amount, 'note': note};
  factory Expense.fromJson(Map<String, dynamic> j) =>
      Expense(j['id'] as String, j['by'] as String, j['amount'] as int, j['note'] as String);
}

class Person {
  const Person(this.member, this.paid, this.share);
  final Member member;
  final int paid;
  final int share;

  /// Above 0: still has to pay. Below 0: paid too much, gets money back.
  int get due => share - paid;
}

class Transfer {
  const Transfer(this.from, this.to, this.amount);
  final Member from;
  final Member to;
  final int amount;
}

class Result {
  const Result(this.total, this.average, this.people, this.transfers);
  final int total;
  final int average;
  final List<Person> people;
  final List<Transfer> transfers;

  /// The longest bar: the most anyone paid, or the share if that is more.
  int get scale => people.fold(max(average, 1), (m, p) => max(m, p.paid));

  Person? get top {
    Person? best;
    for (final p in people) {
      if (p.paid > (best?.paid ?? 0)) best = p;
    }
    return best;
  }
}

/// Splits every expense equally between all members.
Result calculate(List<Member> members, List<Expense> expenses) {
  final total = expenses.fold(0, (sum, e) => sum + e.amount);
  final n = members.length;
  if (n == 0) return Result(total, 0, const [], const []);

  final paid = <String, int>{};
  for (final e in expenses) {
    paid[e.by] = (paid[e.by] ?? 0) + e.amount;
  }
  final base = total ~/ n;
  final extra = total % n; // leftover poisha, one each to the first few
  final people = [
    for (var i = 0; i < n; i++)
      Person(members[i], paid[members[i].id] ?? 0, base + (i < extra ? 1 : 0)),
  ];
  return Result(total, (total / n).round(), people, _settle(people));
}

/// Biggest debtor pays biggest creditor until all are even: at most n - 1 transfers.
List<Transfer> _settle(List<Person> people) {
  final left = {for (final p in people) p.member: p.due};
  final transfers = <Transfer>[];
  while (true) {
    final from = left.entries.reduce((a, b) => b.value > a.value ? b : a);
    final to = left.entries.reduce((a, b) => b.value < a.value ? b : a);
    if (from.value <= 0) return transfers;
    final amount = min(from.value, -to.value);
    transfers.add(Transfer(from.key, to.key, amount));
    left[from.key] = from.value - amount;
    left[to.key] = to.value + amount;
  }
}
