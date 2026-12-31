import 'calc.dart';

const _digits = '০১২৩৪৫৬৭৮৯';
const _months = [
  'জানুয়ারি', 'ফেব্রুয়ারি', 'মার্চ', 'এপ্রিল', 'মে', 'জুন', //
  'জুলাই', 'আগস্ট', 'সেপ্টেম্বর', 'অক্টোবর', 'নভেম্বর', 'ডিসেম্বর',
];

String bangla(Object value) =>
    value.toString().replaceAllMapped(RegExp(r'\d'), (m) => _digits[int.parse(m[0]!)]);

/// 12345650 -> ৳১,২৩,৪৫৬.৫০
String taka(int poisha) {
  final whole = (poisha ~/ 100).toString();
  final rest = poisha % 100;
  final cut = whole.length - 3;
  final grouped = cut <= 0
      ? whole
      : '${whole.substring(0, cut).replaceAllMapped(RegExp(r'\d(?=(\d\d)+$)'), (m) => '${m[0]},')},${whole.substring(cut)}';
  return bangla('৳$grouped${rest == 0 ? '' : '.${rest.toString().padLeft(2, '0')}'}');
}

/// "১,২৫০.৫০" or "1250.5" -> 125050. Null when it is not a positive amount.
int? parseAmount(String text) {
  final s = text
      .replaceAllMapped(RegExp('[$_digits]'), (m) => '${_digits.indexOf(m[0]!)}')
      .replaceAll(RegExp(r'[,\s৳]'), '');
  final m = RegExp(r'^(\d{0,8})(?:\.(\d{0,2}))?$').firstMatch(s);
  if (m == null) return null;
  final poisha = (int.tryParse(m[1]!) ?? 0) * 100 + (int.tryParse((m[2] ?? '').padRight(2, '0')) ?? 0);
  return poisha > 0 ? poisha : null;
}

String date(DateTime d) => '${bangla(d.day)} ${_months[d.month - 1]}, ${bangla(d.year)}';

/// Paid more than the share: minus, gets it back. Paid less: plus, still has to give.
String dueText(int due) => due > 0
    ? '+${taka(due)} দেবে'
    : due < 0
    ? '−${taka(-due)} পাবে'
    : 'সমান সমান';

String summary(String trip, Result r) => [
  '${trip.trim().isEmpty ? 'ট্যুরের' : trip.trim()} হিসাব',
  'মোট ${taka(r.total)}, জনপ্রতি ${taka(r.average)}',
  '',
  for (final p in r.people) '${p.member.name}: দিয়েছে ${taka(p.paid)}, ${dueText(p.due)}',
  if (r.transfers.isNotEmpty) ...['', 'কে কাকে দেবে:'],
  for (final t in r.transfers) '${t.from.name} → ${t.to.name}: ${taka(t.amount)}',
].join('\n');
