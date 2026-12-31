// Draws the launcher icons for Android 7: flutter test tool/icons_test.dart
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('write launcher icons', (tester) async {
    await tester.runAsync(() async {
      for (final (dir, px) in [('mdpi', 48), ('hdpi', 72), ('xhdpi', 96), ('xxhdpi', 144), ('xxxhdpi', 192)]) {
        final rec = PictureRecorder();
        final c = Canvas(rec)..scale(px / 64);
        c.drawRRect(RRect.fromLTRBR(2, 2, 62, 62, const Radius.circular(15)), Paint()..color = const Color(0xFFFFC62E));
        final paper = Path()..moveTo(16, 12)..lineTo(48, 12)..lineTo(48, 52);
        for (final (i, x) in [42.7, 37.4, 32.0, 26.6, 21.3, 16.0].indexed) {
          paper.lineTo(x, i.isEven ? 48 : 52);
        }
        c.drawPath(paper..close(), Paint()..color = const Color(0xFFFFFFFF));
        final line = Paint()
          ..color = const Color(0xFF1C1917)
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round;
        c.drawLine(const Offset(23, 25), const Offset(41, 25), line);
        c.drawLine(const Offset(23, 35), const Offset(41, 35), line);
        final image = await rec.endRecording().toImage(px, px);
        final png = await image.toByteData(format: ImageByteFormat.png);
        File('android/app/src/main/res/mipmap-$dir/ic_launcher.png').writeAsBytesSync(png!.buffer.asUint8List());
      }
    });
  });
}
