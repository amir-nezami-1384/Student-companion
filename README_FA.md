# همراه دانشجو | Student Companion

دستیار جامع دانشجویی برای اندروید — Flutter، کاملاً آفلاین، فارسی و راست‌چین، با تقویم شمسی و تم روشن/تاریک.

> ⚠️ **وضعیت صادقانه:** این سورس در محیطی نوشته شد که Flutter/Android SDK و اینترنت نداشت. بنابراین **تا این لحظه کامپایل نشده، تست‌ها اجرا نشده و APK ساخته/نصب نشده است.** جزئیات در `docs/TEST_REPORT.md` و `docs/KNOWN_ISSUES.md`.

## ۱. پیش‌نیازها (یک‌بار نصب)
1. **Flutter SDK** (نسخه Stable، ترجیحاً ۳٫۲۴ یا بالاتر): https://docs.flutter.dev/get-started/install
2. **Android Studio** (برای Android SDK) و پذیرفتن لایسنس‌ها: `flutter doctor --android-licenses`
3. دستور `flutter doctor` باید برای Android ✓ بدهد.

## ۲. آماده‌سازی پروژه
داخل پوشه پروژه (کنار `pubspec.yaml`) این دستور را اجرا کنید:

```
dart tool/setup.dart
```
این اسکریپت پوشه `android` را می‌سازد، آیکون و Splash و Manifest اختصاصی را کپی می‌کند، تنظیمات Gradle لازم برای اعلان‌ها را انجام می‌دهد و `flutter pub get` را اجرا می‌کند.

## ۳. اجرا و بررسی
```
flutter analyze
flutter test
flutter run          # با گوشی یا شبیه‌ساز
```

## ۴. ساخت APK نهایی
```
flutter build apk --release
```
خروجی: `build/app/outputs/flutter-apk/app-release.apk` — آن را روی گوشی کپی و نصب کنید (نصب از منبع ناشناس را مجاز کنید).
> APK با کلید debug امضا می‌شود؛ برای نصب شخصی کافی است. برای انتشار در مارکت‌ها باید Keystore اختصاصی بسازید.

**ساخت APK بدون نصب چیزی روی کامپیوتر:** پروژه را در یک مخزن GitHub بارگذاری کنید و در تب Actions گزینه «Build APK» را اجرا کنید (`.github/workflows/build_apk.yml`).

## ۵. اگر خطا دیدید
خطای کامل `flutter analyze` یا `flutter build apk` را برای من بفرستید؛ رفعش با من است.

## ۶. فونت فارسی (اختیاری)
پیش‌فرض از فونت سیستم استفاده می‌شود. برای ظاهر بهتر، فونت Vazirmatn را در `assets/fonts/` بگذارید و بخش `fonts` در `pubspec.yaml` را از حالت کامنت خارج کنید.

## ۷. ساختار پروژه
```
lib/
  main.dart / app.dart          راه‌اندازی، Splash، تم، مسیرها
  core/                         دیتابیس، تنظیمات، اعلان‌ها، پشتیبان، ابزارها، ویجت‌های مشترک
  data/                         مدل‌ها و منطق تقویم
  features/                     home, schedule, courses, tasks, exams, gpa, study, stats, notes, settings, splash
design/                         آیکون (SVG/PNG ۱۰۲۴)، Foreground/Background Adaptive
android_overlay/                آیکون لانچر، Splash، Manifest (توسط setup.dart کپی می‌شود)
tool/make_icons.py              تولید همه گرافیک‌ها از یک هندسه (Python + Pillow)
test/                           تست‌های واحد
docs/                           گزارش تست، مشکلات، قالب پشتیبان
```
هر قابلیت در پوشه جدای خودش است؛ افزودن ماژول جدید یعنی یک پوشه در `features/` و یک مسیر در `core/router.dart`.

## ۸. تصمیم‌های فنی (و دلیل)
- **SQLite با `sqflite` (بدون Drift):** Drift به تولید کد (`build_runner`) نیاز دارد و در این محیط قابل اجرا/بررسی نبود؛ `sqflite` همان SQLite است، بدون مرحله تولید کد و ریسک کمتر. مهاجرت با `schemaVersion` و `_onUpgrade` آماده است.
- **Riverpod** بدون تولید کد؛ **go_router** برای مسیریابی؛ **fl_chart** برای نمودار خطی؛ نمودار میله‌ای سبک و بدون وابستگی.
- **تقویم شمسی:** تبدیل تاریخ با `shamsi_date`؛ انتخابگر تاریخ شمسی را خودم ساخته‌ام (راست‌چین، بدون وابستگی اضافه).
- **زمان‌بندی اعلان:** `inexactAllowWhileIdle` (بدون مجوز Exact Alarm)؛ ممکن است چند دقیقه تأخیر داشته باشد.

## ۹. امکانات
داشبورد • برنامه (روزانه/هفتگی/ماهانه + تشخیص تداخل) • دروس • تکالیف • امتحانات (شمارش معکوس) • معدل (ترمی/کل/وزنی/موقت/احتمالی) • مطالعه و پومودورو (ماندگار با بستن برنامه) • آمار (نمودارها از داده واقعی) • یادداشت‌ها (جست‌وجو و دسته‌بندی) • اعلان‌های محلی • پشتیبان‌گیری/بازیابی با اعتبارسنجی • تم روشن/تاریک/خودکار.
