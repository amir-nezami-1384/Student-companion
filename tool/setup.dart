// اسکریپت آماده‌سازی پروژه (فقط یک‌بار اجرا شود):
//   dart tool/setup.dart
// کارها: ساخت پوشه android با flutter create، کپی آیکون/Splash/Manifest، تنظیم Gradle و flutter pub get
import 'dart:io';

Future<void> main() async {
  final root = Directory.current;
  if (!File('${root.path}/pubspec.yaml').existsSync()) {
    stderr.writeln('این اسکریپت را داخل پوشه پروژه (کنار pubspec.yaml) اجرا کنید.');
    exit(1);
  }
  final keep = <String, String>{
    for (final f in ['pubspec.yaml', 'analysis_options.yaml', 'lib/main.dart', '.gitignore'])
      if (File(f).existsSync()) f: File(f).readAsStringSync(),
  };

  if (!Directory('android').existsSync()) {
    print('▶ ساخت پروژه اندروید (flutter create)...');
    final r = await Process.run('flutter', ['create', '--org', 'ir.studentcompanion', '--project-name', 'student_companion', '--platforms', 'android', '.'], runInShell: true);
    stdout.write(r.stdout);
    stderr.write(r.stderr);
    if (r.exitCode != 0) { stderr.writeln('flutter create ناموفق بود.'); exit(2); }
  }
  // فایل‌های خود پروژه را در صورت بازنویسی برمی‌گردانیم
  keep.forEach((k, v) => File(k).writeAsStringSync(v));
  final wt = File('test/widget_test.dart');
  if (wt.existsSync() && wt.readAsStringSync().contains('MyApp')) wt.deleteSync();

  print('▶ کپی آیکون، Splash و Manifest...');
  final overlay = Directory('android_overlay');
  for (final e in overlay.listSync(recursive: true)) {
    if (e is! File) continue;
    final rel = e.path.substring(overlay.path.length + 1);
    final dest = File('android/$rel');
    dest.parent.createSync(recursive: true);
    e.copySync(dest.path);
  }
  // قالب پیش‌فرض فلاتر یک launch_background در drawable-v21 می‌سازد که Splash ما را پنهان می‌کند؛ حذف می‌شود.
  final v21 = File('android/app/src/main/res/drawable-v21/launch_background.xml');
  if (v21.existsSync()) v21.deleteSync();
  final defIcon = File('android/app/src/main/res/mipmap-hdpi/ic_launcher.png');
  if (!defIcon.existsSync()) stderr.writeln('هشدار: آیکون کپی نشد.');

  print('▶ تنظیم Gradle (desugaring برای اعلان‌ها)...');
  _patchGradle();

  print('▶ flutter pub get ...');
  final g = await Process.start('flutter', ['pub', 'get'], runInShell: true, mode: ProcessStartMode.inheritStdio);
  exit(await g.exitCode);
}

void _patchGradle() {
  final kts = File('android/app/build.gradle.kts');
  final groovy = File('android/app/build.gradle');
  if (kts.existsSync()) {
    var s = kts.readAsStringSync();
    if (!s.contains('isCoreLibraryDesugaringEnabled')) {
      s = s.replaceFirst('compileOptions {', 'compileOptions {\n        isCoreLibraryDesugaringEnabled = true');
      s += '\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.4")\n}\n';
      kts.writeAsStringSync(s);
    }
  } else if (groovy.existsSync()) {
    var s = groovy.readAsStringSync();
    if (!s.contains('coreLibraryDesugaringEnabled')) {
      s = s.replaceFirst('compileOptions {', 'compileOptions {\n        coreLibraryDesugaringEnabled true');
      s += "\ndependencies {\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.0.4'\n}\n";
      groovy.writeAsStringSync(s);
    }
  } else {
    stderr.writeln('فایل build.gradle پیدا نشد؛ مرحله Gradle انجام نشد.');
  }
}
