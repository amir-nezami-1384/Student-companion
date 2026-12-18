import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/widgets/logo.dart';

/// Splash داخل Flutter؛ ادامه‌ی Splash بومی اندروید با همان رنگ و لوگو.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.error});
  final Object? error;
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))..forward();
  late final AnimationController _float = AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();

  @override
  void dispose() {
    _c.dispose();
    _float.dispose();
    super.dispose();
  }

  Animation<double> _iv(double a, double b, Curve cv) => CurvedAnimation(parent: _c, curve: Interval(a, b, curve: cv));

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final book = _iv(0.0, 0.5, Curves.easeOutBack), star = _iv(0.35, 0.8, Curves.elasticOut);
    final title = _iv(0.5, 0.85, Curves.easeOut), tag = _iv(0.65, 1.0, Curves.easeOut);
    final fg = dark ? Colors.white : const Color(0xFF211F33);
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
              colors: dark ? const [Color(0xFF1E1B38), Color(0xFF171624)] : const [Color(0xFFFFFFFF), Color(0xFFF1EEFF)]),
        ),
        child: Stack(children: [
          AnimatedBuilder(
            animation: _float,
            builder: (_, __) => Stack(children: [
              _shape(context, 0.12, 0.16, 46, const Color(0xFF69A9DC), 0, round: true),
              _shape(context, 0.82, 0.22, 34, const Color(0xFFF18BA5), 1),
              _shape(context, 0.20, 0.74, 38, const Color(0xFF59B99C), 2),
              _shape(context, 0.78, 0.70, 52, const Color(0xFFF3B94F), 3, round: true),
            ]),
          ),
          Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              AnimatedBuilder(
                animation: _c,
                builder: (_, __) => CustomPaint(size: const Size(150, 150), painter: LogoPainter(dark: dark, book: book.value, star: star.value)),
              ),
              const SizedBox(height: 22),
              FadeTransition(
                opacity: title,
                child: Column(children: [
                  Text('همراه دانشجو', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: fg)),
                  const SizedBox(height: 2),
                  Text('Student Companion', style: TextStyle(fontSize: 13, letterSpacing: 1.2, color: fg.withAlpha(150))),
                ]),
              ),
              const SizedBox(height: 14),
              FadeTransition(
                opacity: tag,
                child: SlideTransition(
                  position: Tween(begin: const Offset(0, 0.4), end: Offset.zero).animate(tag),
                  child: Text('مسیر موفقیت تحصیلی تو', style: TextStyle(fontSize: 15, color: dark ? const Color(0xFFC9C2FF) : const Color(0xFF7566D9))),
                ),
              ),
              if (widget.error != null) Padding(
                padding: const EdgeInsets.all(24),
                child: Text('خطا در آماده‌سازی برنامه:\n${widget.error}', textAlign: TextAlign.center, style: const TextStyle(color: Colors.redAccent)),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _shape(BuildContext context, double fx, double fy, double s, Color c, int i, {bool round = false}) {
    final size = MediaQuery.sizeOf(context);
    final t = _float.value * 2 * pi + i * 1.7;
    return Positioned(
      left: size.width * fx + sin(t) * 8,
      top: size.height * fy + cos(t) * 10,
      child: Opacity(
        opacity: 0.22,
        child: Transform.rotate(
          angle: round ? 0 : t * 0.3,
          child: Container(width: s, height: s, decoration: BoxDecoration(color: c, shape: round ? BoxShape.circle : BoxShape.rectangle, borderRadius: round ? null : BorderRadius.circular(10))),
        ),
      ),
    );
  }
}
