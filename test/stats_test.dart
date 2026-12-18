import 'package:flutter_test/flutter_test.dart';
import 'package:student_companion/data/models.dart';
import 'package:student_companion/features/stats/stats_calc.dart';

StudySession s(DateTime d, int sec) => StudySession(startedAt: d, endedAt: d.add(Duration(seconds: sec)), durationSec: sec);

void main() {
  final today = DateTime(2024, 3, 27, 12); // چهارشنبه
  final m = StatsCalc.byDay([s(DateTime(2024, 3, 27, 9), 3600), s(DateTime(2024, 3, 27, 15), 1800), s(DateTime(2024, 3, 25, 9), 600), s(DateTime(2024, 3, 23, 9), 900)]);

  test('جمع روزانه', () {
    expect(StatsCalc.sumOn(m, today), 5400);
    expect(StatsCalc.sumOn(m, DateTime(2024, 3, 26)), 0);
  });
  test('هفت روز آخر (قدیمی به جدید)', () {
    final l = StatsCalc.lastDays(m, today, 7);
    expect(l.length, 7);
    expect(l.last, 5400);
    expect(l[l.length - 3], 600);
  });
  test('هفته شمسی از شنبه', () {
    expect(StatsCalc.sumWeekOf(m, today), 5400 + 600 + 900);
    expect(StatsCalc.lastWeeks(m, today, 2).first, 0);
  });
  test('ماه شمسی', () {
    // ۲۷ مارس ۲۰۲۴ = ۸ فروردین ۱۴۰۳؛ کل جلسات در همین ماه است
    expect(StatsCalc.sumMonthOf(m, today), 5400 + 600 + 900);
    final r = StatsCalc.lastMonths(m, today, 3);
    expect(r.last.$1, 'فروردین');
    expect(r.last.$2, 6900);
  });
}
