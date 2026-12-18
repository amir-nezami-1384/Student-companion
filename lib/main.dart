import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app.dart';
import 'core/db/app_database.dart';
import 'core/notifications/notification_service.dart';
import 'core/providers.dart';
import 'core/settings.dart';
import 'core/theme/app_theme.dart';
import 'features/splash/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BootRoot());
}

class _Boot {
  _Boot(this.db, this.notif, this.settings);
  final AppDatabase db;
  final NotificationService notif;
  final AppSettings settings;
}

/// آماده‌سازی واقعی (دیتابیس، تنظیمات، اعلان‌ها) هم‌زمان با انیمیشن Splash انجام می‌شود.
/// انتقال به صفحه اصلی وقتی انجام می‌شود که هم آماده‌سازی تمام شده و هم انیمیشن لوگو به نمایش رسیده باشد (حدود ۱٫۳ ثانیه).
class BootRoot extends StatefulWidget {
  const BootRoot({super.key});
  @override
  State<BootRoot> createState() => _BootRootState();
}

class _BootRootState extends State<BootRoot> {
  _Boot? _boot;
  Object? _error;
  bool _animDone = false;

  @override
  void initState() {
    super.initState();
    _start();
    Future.delayed(const Duration(milliseconds: 1300), () {
      if (mounted) setState(() => _animDone = true);
    });
  }

  Future<void> _start() async {
    try {
      final db = await AppDatabase.open();
      final settings = AppSettings(await db.loadSettings());
      final notif = NotificationService();
      await notif.init();
      if (mounted) setState(() => _boot = _Boot(db, notif, settings));
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ready = _boot != null && _animDone;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      child: ready
          ? ProviderScope(
              key: const ValueKey('app'),
              overrides: [
                dbProvider.overrideWithValue(_boot!.db),
                notifProvider.overrideWithValue(_boot!.notif),
                initialSettingsProvider.overrideWithValue(_boot!.settings),
              ],
              child: const StudentApp(),
            )
          : MaterialApp(
              key: const ValueKey('splash'),
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: ThemeMode.system,
              locale: appLocale,
              supportedLocales: const [appLocale],
              localizationsDelegates: appDelegates,
              home: SplashScreen(error: _error),
            ),
    );
  }
}
