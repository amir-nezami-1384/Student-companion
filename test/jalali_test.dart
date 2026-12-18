import 'package:flutter_test/flutter_test.dart';
import 'package:student_companion/core/utils/fa.dart';
import 'package:student_companion/core/utils/time_utils.dart';

void main() {
  test('تبدیل شمسی ↔ میلادی', () {
    expect(fromJ(1403, 1, 1), DateTime(2024, 3, 20));
    expect(fromJ(1404, 1, 1), DateTime(2025, 3, 21));
    expect(fromJ(1399, 12, 30), DateTime(2021, 3, 20));
    final j = toJ(DateTime(2024, 3, 20));
    expect([j.year, j.month, j.day], [1403, 1, 1]);
  });

  test('طول ماه‌ها و سال کبیسه', () {
    expect(jMonthLength(1403, 1), 31);
    expect(jMonthLength(1403, 7), 30);
    expect(jMonthLength(1403, 12), 30); // کبیسه
    expect(jMonthLength(1404, 12), 29);
  });

  test('روز هفته شمسی (شنبه = ۰)', () {
    expect(weekdayIndex(DateTime(2024, 3, 23)), 0); // شنبه
    expect(weekdayIndex(DateTime(2024, 3, 29)), 6); // جمعه
  });

  test('ارقام فارسی', () {
    expect(fa('12:30'), '۱۲:۳۰');
    expect(toLatinDigits('۱۲٫۵'), '12.5');
    expect(parseNum('۱۸٫۷۵'), 18.75);
  });

  test('نمایش تاریخ', () {
    expect(jDate(DateTime(2024, 3, 20)), '۱۴۰۳/۰۱/۰۱');
    expect(jDateLong(DateTime(2024, 3, 20)), 'چهارشنبه ۱ فروردین ۱۴۰۳');
  });

  test('nextWeekly و nextDaily', () {
    final now = DateTime(2024, 3, 20, 10); // چهارشنبه (index 4)
    expect(nextWeekly(4, 11 * 60, now), DateTime(2024, 3, 20, 11));
    expect(nextWeekly(4, 9 * 60, now), DateTime(2024, 3, 27, 9));
    expect(nextWeekly(0, 8 * 60, now), DateTime(2024, 3, 23, 8));
    expect(nextDaily(9 * 60, now), DateTime(2024, 3, 21, 9));
    expect(nextDaily(18 * 60, now), DateTime(2024, 3, 20, 18));
  });

  test('شروع هفته شمسی', () {
    expect(weekStart(DateTime(2024, 3, 27)), DateTime(2024, 3, 23));
    expect(weekStart(DateTime(2024, 3, 23)), DateTime(2024, 3, 23));
  });
}
