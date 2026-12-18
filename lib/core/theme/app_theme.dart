import 'package:flutter/material.dart';

class AppColors {
  static const purple = Color(0xFF7566D9);
  static const yellow = Color(0xFFF3B94F);
  static const green = Color(0xFF59B99C);
  static const pink = Color(0xFFF18BA5);
  static const blue = Color(0xFF69A9DC);
  static const darkBg = Color(0xFF171624);
  static const darkCard = Color(0xFF27243B);
  static const lightBg = Color(0xFFF6F5FB);
  static const palette = <Color>[
    purple, yellow, green, pink, blue,
    Color(0xFFF4A261), Color(0xFF8E7CC3), Color(0xFF4DB6AC), Color(0xFFE57373), Color(0xFF7986CB),
  ];
}

Color tint(Color c, double o) => c.withAlpha((o * 255).round());

extension Ctx on BuildContext {
  ThemeData get th => Theme.of(this);
  bool get dark => th.brightness == Brightness.dark;
  ColorScheme get cs => th.colorScheme;
  TextTheme get tt => th.textTheme;
  Color get card => dark ? AppColors.darkCard : Colors.white;
  Color get muted => cs.onSurface.withAlpha(150);
  Color get border => dark ? const Color(0x22FFFFFF) : const Color(0x14000000);
  Color get fieldFill => dark ? const Color(0xFF312D4A) : const Color(0xFFF1EFFA);
}

class AppTheme {
  static const _font = 'Vazirmatn';

  static ThemeData get light {
    final cs = ColorScheme.fromSeed(seedColor: AppColors.purple, brightness: Brightness.light).copyWith(
      primary: AppColors.purple,
      onPrimary: Colors.white,
      secondary: AppColors.green,
      tertiary: AppColors.yellow,
      surface: Colors.white,
      onSurface: const Color(0xFF211F33),
    );
    return _base(cs, AppColors.lightBg);
  }

  static ThemeData get dark {
    final cs = ColorScheme.fromSeed(seedColor: AppColors.purple, brightness: Brightness.dark).copyWith(
      primary: const Color(0xFF9C90EE),
      onPrimary: const Color(0xFF171624),
      secondary: AppColors.green,
      tertiary: AppColors.yellow,
      surface: AppColors.darkCard,
      onSurface: const Color(0xFFEDEBF7),
    );
    return _base(cs, AppColors.darkBg);
  }

  static ThemeData _base(ColorScheme cs, Color bg) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: cs,
      scaffoldBackgroundColor: bg,
      fontFamily: _font,
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        foregroundColor: cs.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(fontFamily: _font, fontSize: 20, fontWeight: FontWeight.w700, color: cs.onSurface),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        backgroundColor: cs.brightness == Brightness.dark ? AppColors.darkCard : Colors.white,
        indicatorColor: tint(cs.primary, 0.18),
        labelTextStyle: WidgetStatePropertyAll(TextStyle(fontFamily: _font, fontSize: 12, color: cs.onSurface)),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: const Size(0, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
      ),
    );
  }
}
