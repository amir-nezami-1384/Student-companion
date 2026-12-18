import 'package:flutter/material.dart';
import 'logo_shapes.dart';

/// لوگوی «کتاب باز + ستاره». book و star مقدار انیمیشن (۰ تا ۱) هستند.
class LogoPainter extends CustomPainter {
  LogoPainter({required this.dark, this.book = 1, this.star = 1});
  final bool dark;
  final double book, star;

  @override
  void paint(Canvas canvas, Size size) {
    final left = dark ? const Color(0xFFEDEAFF) : const Color(0xFF7566D9);
    final right = dark ? const Color(0xFFC9C2FF) : const Color(0xFF9A8EEA);
    const green = Color(0xFF59B99C), yellow = Color(0xFFF3B94F);
    canvas.save();
    canvas.scale(size.width / 108, size.height / 108);
    final bt = book.clamp(0.0, 1.0);
    final alpha = (bt * 255).round();
    canvas.drawPath(LogoShapes.edge(), Paint()..color = green.withAlpha(alpha));
    for (final e in [(LogoShapes.leftPage(), left, 53.0), (LogoShapes.rightPage(), right, 55.0)]) {
      canvas.save();
      canvas.translate(e.$3, 0);
      canvas.scale(0.15 + 0.85 * bt, 1);
      canvas.translate(-e.$3, 0);
      canvas.drawPath(e.$1, Paint()..color = e.$2.withAlpha(alpha));
      canvas.restore();
    }
    canvas.save();
    canvas.translate(54, 30);
    canvas.scale(star.clamp(0.0, 1.4));
    canvas.rotate((1 - star.clamp(0.0, 1.0)) * -1.4);
    canvas.translate(-54, -30);
    canvas.drawPath(LogoShapes.star(), Paint()..color = yellow.withAlpha((star.clamp(0.0, 1.0) * 255).round()));
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(LogoPainter o) => o.book != book || o.star != star || o.dark != dark;
}

class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 96});
  final double size;
  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size(size, size),
        painter: LogoPainter(dark: Theme.of(context).brightness == Brightness.dark),
      );
}
