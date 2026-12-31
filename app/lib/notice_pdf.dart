// The notice is painted with Flutter's own canvas, because that shapes Bangla
// conjuncts correctly and Dart PDF packages do not. Each page then goes into the
// PDF as one compressed image, so the text in the file cannot be selected.
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'calc.dart';
import 'format.dart';
import 'widgets.dart';

const _w = 595.0, _h = 842.0, _m = 40.0; // A4 in points
const _scale = 3;
const _box = Color(0xFFFFF5D6);

typedef PageImage = ({int width, int height, Uint8List data});

Future<Uint8List> noticePdf(String title, DateTime day, Result r, List<Expense> expenses) async {
  final pages = <PageImage>[];
  for (final picture in _Notice(title, day, r, expenses).draw()) {
    final image = await picture.toImage(_w.toInt() * _scale, _h.toInt() * _scale);
    picture.dispose();
    final rgba = (await image.toByteData())!.buffer.asUint8List();
    final (width, height) = (image.width, image.height);
    image.dispose();
    pages.add((width: width, height: height, data: await _deflate(rgba)));
  }
  return buildPdf(pages);
}

/// RGBA to compressed RGB, away from the UI thread.
Future<Uint8List> _deflate(Uint8List rgba) => Isolate.run(() {
  final rgb = Uint8List(rgba.length ~/ 4 * 3);
  for (var i = 0, o = 0; i < rgba.length; i += 4) {
    rgb[o++] = rgba[i];
    rgb[o++] = rgba[i + 1];
    rgb[o++] = rgba[i + 2];
  }
  return Uint8List.fromList(zlib.encode(rgb));
});

Uint8List buildPdf(List<PageImage> pages) {
  final out = BytesBuilder(copy: false);
  final offsets = <int>[];
  void put(String s) => out.add(latin1.encode(s));
  void obj(void Function() body) {
    offsets.add(out.length);
    put('${offsets.length} 0 obj\n');
    body();
    put('\nendobj\n');
  }

  put('%PDF-1.4\n');
  obj(() => put('<< /Type /Catalog /Pages 2 0 R >>'));
  obj(() => put('<< /Type /Pages /Count ${pages.length} /Kids [${[for (var i = 0; i < pages.length; i++) '${3 + i * 3} 0 R'].join(' ')}] >>'));
  const draw = 'q 595 0 0 842 0 0 cm /Im Do Q';
  for (final p in pages) {
    final id = offsets.length + 1;
    obj(() => put('<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Contents ${id + 1} 0 R /Resources << /XObject << /Im ${id + 2} 0 R >> >> >>'));
    obj(() => put('<< /Length ${draw.length} >>\nstream\n$draw\nendstream'));
    obj(() {
      put('<< /Type /XObject /Subtype /Image /Width ${p.width} /Height ${p.height} /ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /FlateDecode /Length ${p.data.length} >>\nstream\n');
      out.add(p.data);
      put('\nendstream');
    });
  }
  final start = out.length;
  put('xref\n0 ${offsets.length + 1}\n0000000000 65535 f \n');
  for (final o in offsets) {
    put('${'$o'.padLeft(10, '0')} 00000 n \n');
  }
  put('trailer\n<< /Size ${offsets.length + 1} /Root 1 0 R >>\nstartxref\n$start\n%%EOF\n');
  return out.takeBytes();
}

class _Notice {
  _Notice(this.title, this.day, this.r, this.expenses);
  final String title;
  final DateTime day;
  final Result r;
  final List<Expense> expenses;

  final _pages = <(ui.PictureRecorder, Canvas)>[];
  late Canvas g;
  double y = 0;

  TextPainter _layout(String s, double size, FontWeight weight, Color color, double width, int lines) => TextPainter(
    text: TextSpan(
      text: s,
      style: TextStyle(fontFamily: 'Anek', fontSize: size, fontWeight: weight, color: color, height: 1.15),
    ),
    textDirection: TextDirection.ltr,
    maxLines: lines,
    ellipsis: '…',
  )..layout(maxWidth: width);

  /// Draws text on a baseline and returns its width.
  double _text(
    String s, double x, double base, {
    double size = 12, FontWeight weight = FontWeight.w400, Color color = C.ink,
    double width = _w, double align = 0, bool shrink = false, int lines = 1,
  }) {
    var p = _layout(s, size, weight, color, width, lines);
    // money is never cut short, it gets smaller instead
    while (shrink && p.didExceedMaxLines && size > 6) {
      p.dispose();
      p = _layout(s, size -= .5, weight, color, width, lines);
    }
    final w = p.width;
    p.paint(g, Offset(x - w * align, base - p.computeDistanceToActualBaseline(TextBaseline.alphabetic)));
    p.dispose();
    return w;
  }

  void _round(double x, double top, double w, double h, double r, Color color) =>
      g.drawRRect(RRect.fromLTRBR(x, top, x + w, top + h, Radius.circular(r)), Paint()..color = color);

  void _newPage() {
    final recorder = ui.PictureRecorder();
    g = Canvas(recorder)..scale(_scale.toDouble());
    g.drawRect(const Rect.fromLTWH(0, 0, _w, _h), Paint()..color = const Color(0xFFFFFFFF));
    _pages.add((recorder, g));
    if (_pages.length > 1) g.drawRect(const Rect.fromLTWH(0, 0, _w, 14), Paint()..color = C.sun);
    y = 50;
  }

  void _need(double h) {
    if (y + h > _h - 44) _newPage();
  }

  void _heading(String s, double next) {
    _need(34 + next);
    _text(s, _m, y + 16, size: 17, weight: FontWeight.w800);
    y += 28;
  }

  List<ui.Picture> draw() {
    _newPage();
    _header();
    _people();
    _transfers();
    _expenses();
    for (final (i, page) in _pages.indexed) {
      g = page.$2;
      _text('Same Sheet দিয়ে তৈরি', _m, _h - 20, size: 11, color: C.soft);
      _text('পৃষ্ঠা ${bangla(i + 1)}/${bangla(_pages.length)}', _w - _m, _h - 20, size: 11, color: C.soft, align: 1);
    }
    return [for (final p in _pages) p.$1.endRecording()];
  }

  void _header() {
    g.drawRect(const Rect.fromLTWH(0, 0, _w, 196), Paint()..color = C.sun);
    g.drawCircle(const Offset(478, 100), 42, Paint()..color = C.pale);
    for (final (i, (h, color)) in const [(94.0, C.hill1), (56.0, C.hill2), (28.0, C.get)].indexed) {
      g.drawPath(hill(hillShapes[i], _w, h, 196), Paint()..color = color);
    }
    _text('ট্যুরের হিসাব', _m, 48, size: 14, weight: FontWeight.w600);
    _text(date(day), _w - _m, 48, size: 13, align: 1);
    _text(title, _m, 88, size: 35, weight: FontWeight.w800, width: 380, lines: 2);

    const third = (_w - 2 * _m - 24) / 3;
    for (final (i, (label, value)) in [
      ('মোট খরচ', taka(r.total)),
      ('প্রত্যেকের ভাগে', taka(r.average)),
      ('মেম্বার', '${bangla(r.people.length)} জন'),
    ].indexed) {
      final x = _m + i * (third + 12);
      _round(x, 212, third, 56, 12, _box);
      _text(label, x + 14, 232, color: C.soft);
      _text(value, x + 14, 256, size: 22, weight: FontWeight.w800, width: third - 24, shrink: true);
    }
    y = 286;
  }

  void _people() {
    _heading('কে কত দিয়েছে', 70);
    const half = (_w - 2 * _m - 12) / 2;
    const bar = half - 28;
    for (final (i, p) in r.people.indexed) {
      if (i.isEven) _need(70);
      final x = _m + i % 2 * (half + 12);
      _round(x, y, half, 64, 12, const Color(0xFFF8F4EC));
      g.drawCircle(Offset(x + 28, y + 26), 15, Paint()..color = C.member(i));
      _text(initialOf(p.member.name), x + 28, y + 31, size: 14, weight: FontWeight.w800, color: const Color(0xFFFFFFFF), align: .5);
      _text(p.member.name, x + 52, y + 21, size: 14, weight: FontWeight.w600, width: half - 66);
      final due = _text(dueText(p.due), x + half - 14, y + 39, size: 13, weight: FontWeight.w800, color: C.due(p.due), align: 1, width: 110, shrink: true);
      _text('দিয়েছে ${taka(p.paid)}', x + 52, y + 39, size: 11, color: C.soft, width: half - 74 - due, shrink: true);
      final even = bar * (p.paid < p.share ? p.paid : p.share) / r.scale;
      _round(x + 14, y + 50, bar, 5, 2.5, const Color(0xFFE8E1D5));
      if (p.due != 0) {
        _round(x + 14, y + 50, even + bar * p.due.abs() / r.scale, 5, 2.5, p.due < 0 ? C.get : const Color(0xFFF3A6BD));
      }
      if (even > 0) _round(x + 14, y + 50, even, 5, 2.5, C.sun);
      if (i.isOdd || i == r.people.length - 1) y += 70;
    }
    y += 12;
  }

  void _transfers() {
    _heading('কে কাকে দেবে', 40);
    if (r.transfers.isEmpty) {
      _text('সবাই সমান দিয়েছে, কাউকে কিছু দিতে হবে না।', _m, y + 14, size: 13);
      y += 30;
    }
    for (final t in r.transfers) {
      _need(40);
      _round(_m, y, _w - 2 * _m, 36, 10, _box);
      final x = _m + 26 + _text(t.from.name, _m + 14, y + 23, size: 14, weight: FontWeight.w600, width: 180);
      g.drawPath(
        Path()..moveTo(x, y + 18)..lineTo(x + 22, y + 18)..moveTo(x + 17, y + 13.5)..lineTo(x + 22, y + 18)..lineTo(x + 17, y + 22.5),
        Paint()
          ..color = C.pay
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round,
      );
      _text(t.to.name, x + 34, y + 23, size: 14, weight: FontWeight.w600, width: 160);
      _text(taka(t.amount), _w - _m - 14, y + 24, size: 16, weight: FontWeight.w800, align: 1);
      y += 40;
    }
    y += 14;
  }

  void _expenses() {
    final names = {for (final p in r.people) p.member.id: p.member.name};
    _heading('কোথায় কত খরচ', 24);
    for (final e in expenses) {
      _need(24);
      _text(e.note.isEmpty ? 'খরচ' : e.note, _m, y + 16, size: 13, weight: FontWeight.w600, width: 250);
      _text(names[e.by]!, _m + 270, y + 16, color: C.soft, width: 130);
      _text(taka(e.amount), _w - _m, y + 16, size: 13, weight: FontWeight.w600, align: 1);
      g.drawRect(Rect.fromLTWH(_m, y + 23, _w - 2 * _m, .8), Paint()..color = C.line);
      y += 24;
    }
  }
}
