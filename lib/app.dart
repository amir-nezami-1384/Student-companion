import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/backup/backup_service.dart';
import 'core/providers.dart';
import 'core/router.dart';
import 'core/theme/app_theme.dart';

const appLocale = Locale('fa', 'IR');
const appDelegates = <LocalizationsDelegate<dynamic>>[
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
];

class StudentApp extends ConsumerStatefulWidget {
  const StudentApp({super.key});
  @override
  ConsumerState<StudentApp> createState() => _StudentAppState();
}

class _StudentAppState extends ConsumerState<StudentApp> {
  @override
  void initState() {
    super.initState();
    // کارهای سنگین بعد از اولین فریم: یادآوری‌ها و پشتیبان خودکار
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await ref.read(changesProvider)();
      await BackupService(ref.read(dbProvider)).autoIfDue(ref.read(settingsProvider).autoBackup);
    });
  }

  @override
  Widget build(BuildContext context) {
    final mode = ref.watch(settingsProvider.select((s) => s.themeMode));
    return MaterialApp.router(
      title: 'همراه دانشجو',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: mode,
      locale: appLocale,
      supportedLocales: const [appLocale],
      localizationsDelegates: appDelegates,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
