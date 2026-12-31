import 'dart:math';

import 'package:flutter/material.dart';

import 'format.dart';

abstract final class C {
  static const sun = Color(0xFFFFC62E);
  static const pale = Color(0xFFFFE07D);
  static const ink = Color(0xFF1C1917);
  static const soft = Color(0xFF6A625A);
  static const line = Color(0xFFE9E4DC);
  static const pay = Color(0xFFD6134F);
  static const get = Color(0xFF00705F);
  static const payBox = Color(0xFFFFF0F4);
  static const getBox = Color(0xFFEAF7F3);
  static const hill1 = Color(0xFFF9AB45);
  static const hill2 = Color(0xFFEA6A4C);

  static const members = [pay, get, Color(0xFFC2520A), Color(0xFF2A4BB8), Color(0xFF7A2E8E), Color(0xFF57534E)];
  static Color member(int index) => members[index % members.length];
  static Color due(int due) => due > 0 ? pay : due < 0 ? get : ink;
}

const heavy = TextStyle(fontWeight: FontWeight.w800);
const semi = TextStyle(fontWeight: FontWeight.w600);
const small = TextStyle(fontSize: 14.5, color: C.soft);

/// First whole letter: a Bangla vowel sign stays with its consonant.
String initialOf(String name) => name.characters.first;

class Avatar extends StatelessWidget {
  const Avatar(this.name, this.index, {super.key});
  final String name;
  final int index;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: C.member(index), borderRadius: BorderRadius.circular(11)),
      child: Text(
        initialOf(name),
        textScaler: TextScaler.noScaling,
        style: heavy.copyWith(color: Colors.white, fontSize: 16, height: 1.2),
      ),
    ),
  );
}

/// Shrinks a little while a finger is on it.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.scale = .96});
  final Widget child;
  final double scale;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  void _set(bool v) => setState(() => _down = v);

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => _set(true),
    onPointerUp: (_) => _set(false),
    onPointerCancel: (_) => _set(false),
    child: AnimatedScale(
      scale: _down ? widget.scale : 1,
      duration: Duration(milliseconds: _down ? 90 : 350),
      curve: _down ? Curves.easeOut : Curves.easeOutBack,
      child: widget.child,
    ),
  );
}

class Btn extends StatelessWidget {
  const Btn(this.label, this.onPressed, {super.key, this.color = C.ink, this.ink = Colors.white, this.icon});
  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final Color ink;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Pressable(
    child: FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: color,
        foregroundColor: ink,
        disabledBackgroundColor: color.withValues(alpha: .5),
        disabledForegroundColor: ink,
        minimumSize: const Size(48, 52),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: semi.copyWith(fontFamily: 'Anek', fontSize: 17),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 21), const SizedBox(width: 8)],
          Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1))),
        ],
      ),
    ),
  );
}

/// Frosted look from plain translucency: live blur costs too much on phones.
class Glass extends StatelessWidget {
  const Glass({super.key, required this.child, this.padding = const EdgeInsets.all(18), this.color, this.border});
  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final Color? border;

  @override
  Widget build(BuildContext context) => Pressable(
    scale: .985,
    child: Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? const Color(0xD1FFFFFF),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: border ?? Colors.white, width: 1.5),
      ),
      child: child,
    ),
  );
}

/// Slides up and fades in once, when it first appears.
class Rise extends StatelessWidget {
  const Rise({super.key, required this.child, this.order = 0, this.from = 24});
  final Widget child;
  final int order;
  final double from;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final wait = order * 80;
    final total = wait + 550;
    return TweenAnimationBuilder(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: total),
      curve: Interval(wait / total, 1, curve: Curves.easeOutCubic),
      child: child,
      builder: (_, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, from * (1 - t)), child: child),
      ),
    );
  }
}

/// An amount that counts to its new value.
class Money extends StatelessWidget {
  const Money(this.poisha, {super.key, this.style, this.fromZero = false});
  final int poisha;
  final TextStyle? style;
  final bool fromZero;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    tween: Tween<double>(begin: fromZero ? 0 : null, end: poisha.toDouble()),
    duration: Duration(milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 700),
    curve: Curves.easeOutCubic,
    // whole taka while moving, the exact value at the end
    builder: (_, v, _) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(taka(v == poisha ? poisha : v ~/ 100 * 100), maxLines: 1, style: style),
    ),
  );
}

/// Torn paper edge under the sheet.
class TornEdge extends StatelessWidget {
  const TornEdge({super.key});

  @override
  Widget build(BuildContext context) =>
      const SizedBox(height: 11, width: double.infinity, child: CustomPaint(painter: _TornPainter()));
}

class _TornPainter extends CustomPainter {
  const _TornPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final teeth = (size.width / 20).round();
    final w = size.width / teeth;
    final path = Path()..moveTo(0, -1);
    for (var i = 0; i < teeth; i++) {
      path
        ..lineTo(i * w, 0)
        ..lineTo((i + .5) * w, size.height)
        ..lineTo((i + 1) * w, 0);
    }
    canvas.drawPath(path..lineTo(size.width, -1), Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_TornPainter old) => false;
}

/* ---------- the landscape behind everything ---------- */

/// Painted once; afterwards only the bus and clouds are moved, as ready layers.
class Scene extends StatefulWidget {
  const Scene({super.key});

  @override
  State<Scene> createState() => _SceneState();
}

class _SceneState extends State<Scene> with SingleTickerProviderStateMixin {
  late final _time = AnimationController(vsync: this, duration: const Duration(seconds: 72), value: .1);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _time.stop();
    } else if (!_time.isAnimating) {
      _time.repeat();
    }
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  Widget _mover({required double width, required int laps, required double shift, required Widget child}) =>
      LayoutBuilder(
        builder: (_, box) => AnimatedBuilder(
          animation: _time,
          child: RepaintBoundary(child: child),
          builder: (_, child) {
            final t = (_time.value * laps + shift) % 1;
            return Transform.translate(offset: Offset(t * (box.maxWidth + width) - width, 0), child: child);
          },
        ),
      );

  @override
  Widget build(BuildContext context) {
    final floor = 76 + MediaQuery.viewPaddingOf(context).bottom; // height of the bottom bar
    const cloud = CustomPaint(painter: _CloudPainter());
    return ExcludeSemantics(
      child: IgnorePointer(
        child: RepaintBoundary(
          child: Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(child: CustomPaint(painter: _LandPainter(floor))),
              Positioned(
                top: 90, left: 0, right: 0,
                child: _mover(width: 150, laps: 1, shift: .35,
                    child: const Align(alignment: Alignment.topLeft, child: SizedBox(width: 150, height: 56, child: cloud))),
              ),
              Positioned(
                top: 230, left: 0, right: 0,
                child: _mover(width: 100, laps: 1, shift: .8,
                    child: const Align(alignment: Alignment.topLeft, child: SizedBox(width: 100, height: 38, child: cloud))),
              ),
              Positioned(
                bottom: floor + 12, left: 0, right: 0,
                child: _mover(width: 110, laps: 4, shift: 0,
                    child: const Align(alignment: Alignment.topLeft,
                        child: SizedBox(width: 110, height: 55, child: CustomPaint(painter: _BusPainter())))),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Path hill(List<double> p, double w, double h, double bottom) {
  // p: start y, then x1 y1 x2 y2 x y per curve, all as parts of the width and height
  final top = bottom - h;
  final path = Path()..moveTo(0, top + p[0] * h);
  for (var i = 1; i < p.length; i += 6) {
    path.cubicTo(p[i] * w, top + p[i + 1] * h, p[i + 2] * w, top + p[i + 3] * h, p[i + 4] * w, top + p[i + 5] * h);
  }
  return path..lineTo(w, bottom)..lineTo(0, bottom)..close();
}

const hillShapes = [
  [.6, .1, .2, .2, .15, .32, .5, .44, .8, .52, .05, .66, .22, .8, .4, .9, .5, 1.0, .1],
  [.42, .15, .0, .28, .55, .45, .5, .62, .45, .76, .05, 1.0, .5],
  [.55, .18, .2, .33, .62, .55, .42, .75, .22, .88, .28, 1.0, .5],
];

class _LandPainter extends CustomPainter {
  const _LandPainter(this.floor);
  final double floor;

  @override
  void paint(Canvas canvas, Size size) {
    final Size(width: w, height: h) = size;
    canvas.drawColor(C.sun, BlendMode.src);
    canvas.drawCircle(Offset(w * .8, 150), 66, Paint()..color = C.pale);
    final ground = h - floor;
    for (final (i, (part, color)) in const [(.42, C.hill1), (.28, C.hill2), (.17, C.get)].indexed) {
      canvas.drawPath(hill(hillShapes[i], w, ground * part, ground), Paint()..color = color);
    }
    canvas.drawRect(Rect.fromLTRB(0, ground - 28, w, h), Paint()..color = C.ink);
    final dash = Paint()..color = C.pale;
    for (var x = 0.0; x < w; x += 56) {
      canvas.drawRect(Rect.fromLTWH(x, ground - 14, 30, 3), dash);
    }
  }

  @override
  bool shouldRepaint(_LandPainter old) => old.floor != floor;
}

class _CloudPainter extends CustomPainter {
  const _CloudPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final Size(width: w, height: h) = size;
    var path = Path()..addRRect(RRect.fromLTRBR(0, h * .45, w, h, Radius.circular(h * .28)));
    for (final (x, y, r) in const [(.38, .42, .42), (.66, .52, .34)]) {
      path = Path.combine(PathOperation.union, path,
          Path()..addOval(Rect.fromCircle(center: Offset(w * x, h * y), radius: h * r)));
    }
    canvas.drawPath(path, Paint()..color = const Color(0x99FFFFFF));
  }

  @override
  bool shouldRepaint(_CloudPainter old) => false;
}

class _BusPainter extends CustomPainter {
  const _BusPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 132);
    Paint fill(int c) => Paint()..color = Color(c);
    canvas.drawPath(
      Path()
        ..moveTo(10, 8)..lineTo(102, 8)..cubicTo(113, 8, 120, 18, 122, 32)..lineTo(125, 46)..lineTo(125, 56)
        ..lineTo(6, 56)..lineTo(6, 12)..quadraticBezierTo(6, 8, 10, 8)..close(),
      fill(0xFFD6134F),
    );
    canvas.drawRect(const Rect.fromLTRB(6, 40, 125, 56), fill(0xFFA50C3B));
    for (final x in const [14.0, 39.0, 64.0]) {
      canvas.drawRect(Rect.fromLTWH(x, 15, 20, 17), fill(0xFFFFEEB5));
    }
    canvas.drawPath(
      Path()..moveTo(89, 15)..lineTo(101, 15)..cubicTo(108, 15, 112, 22, 114, 32)..lineTo(89, 32)..close(),
      fill(0xFFFFEEB5),
    );
    canvas.drawRect(const Rect.fromLTWH(18, 3, 28, 5), fill(0xFF1C1917));
    canvas.drawRect(const Rect.fromLTWH(52, 1, 22, 7), fill(0xFF1C1917));
    for (final x in const [32.0, 100.0]) {
      canvas.drawCircle(Offset(x, 55), 10, fill(0xFF1C1917));
      canvas.drawCircle(Offset(x, 55), 4, fill(0xFFFFFFFF));
    }
  }

  @override
  bool shouldRepaint(_BusPainter old) => false;
}

/// One burst of paper bits from the bottom, then nothing.
class Confetti extends StatefulWidget {
  const Confetti({super.key});

  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));

  @override
  void initState() {
    super.initState();
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MediaQuery.disableAnimationsOf(context)
      ? const SizedBox()
      : IgnorePointer(
          child: RepaintBoundary(child: CustomPaint(size: Size.infinite, painter: _ConfettiPainter(_c))),
        );
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t) : super(repaint: t);
  final Animation<double> t;
  final _rnd = Random();
  late final _bits = [
    for (var i = 0; i < 60; i++)
      (x: _rnd.nextDouble() - .5, up: .6 + _rnd.nextDouble() * .9, spin: _rnd.nextDouble() * 14 - 7, color: C.members[i % 5]),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (t.isCompleted) return;
    final s = t.value * 2.4;
    final paint = Paint();
    for (final b in _bits) {
      final spread = 1 - pow(1 - t.value, 3);
      final y = size.height * (.95 - b.up * s * 1.15 + .62 * s * s);
      canvas.save();
      canvas.translate(size.width * (.5 + b.x * spread * 1.2), y);
      canvas.rotate(b.spin * s);
      paint.color = b.color.withValues(alpha: (2 - t.value * 2).clamp(0, 1).toDouble());
      canvas.drawRect(const Rect.fromLTWH(-4, -6, 8, 12), paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => false;
}
