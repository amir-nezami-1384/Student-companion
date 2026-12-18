import 'fa.dart';

/// نزدیک‌ترین زمان آینده برای یک رویداد هفتگی (روز هفته شمسی ۰..۶ و دقیقه از نیمه‌شب).
DateTime nextWeekly(int weekday, int minutes, DateTime now) {
  for (var i = 0; i <= 7; i++) {
    final d = DateTime(now.year, now.month, now.day + i);
    if (weekdayIndex(d) == weekday) {
      final t = DateTime(d.year, d.month, d.day, 0, minutes);
      if (t.isAfter(now)) return t;
    }
  }
  return DateTime(now.year, now.month, now.day + 7, 0, minutes);
}

DateTime nextDaily(int minutes, DateTime now) {
  final t = DateTime(now.year, now.month, now.day, 0, minutes);
  return t.isAfter(now) ? t : DateTime(now.year, now.month, now.day + 1, 0, minutes);
}

/// شروع هفته شمسی (شنبه) برای یک تاریخ.
DateTime weekStart(DateTime d) => DateTime(d.year, d.month, d.day - weekdayIndex(d));

bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
