import '../../core/utils/fa.dart';
import '../../core/utils/time_utils.dart';
import '../../data/models.dart';

/// محاسبات آماری خالص (قابل تست) روی جلسات مطالعه.
class StatsCalc {
  /// ثانیه‌های مطالعه هر روز (کلید: تاریخ بدون ساعت).
  static Map<DateTime, int> byDay(Iterable<StudySession> s) {
    final m = <DateTime, int>{};
    for (final e in s) {
      final d = dateOnly(e.startedAt);
      m[d] = (m[d] ?? 0) + e.durationSec;
    }
    return m;
  }

  static int sumOn(Map<DateTime, int> m, DateTime day) => m[dateOnly(day)] ?? 0;

  /// n روز آخر (قدیمی به جدید) تا و شامل [today].
  static List<int> lastDays(Map<DateTime, int> m, DateTime today, int n) =>
      [for (var i = n - 1; i >= 0; i--) sumOn(m, DateTime(today.year, today.month, today.day - i))];

  /// n هفته آخر (هفته شمسی از شنبه).
  static List<int> lastWeeks(Map<DateTime, int> m, DateTime today, int n) {
    final ws = weekStart(today);
    return [
      for (var i = n - 1; i >= 0; i--)
        () {
          final start = DateTime(ws.year, ws.month, ws.day - 7 * i);
          var sum = 0;
          for (var d = 0; d < 7; d++) { sum += m[DateTime(start.year, start.month, start.day + d)] ?? 0; }
          return sum;
        }()
    ];
  }

  /// n ماه شمسی آخر؛ برچسب‌ها همراه مقدار برمی‌گردند.
  static List<(String, int)> lastMonths(Map<DateTime, int> m, DateTime today, int n) {
    final j = toJ(today);
    final out = <(String, int)>[];
    for (var i = n - 1; i >= 0; i--) {
      var y = j.year, mo = j.month - i;
      while (mo < 1) { mo += 12; y--; }
      var sum = 0;
      for (var d = 1; d <= jMonthLength(y, mo); d++) { sum += m[fromJ(y, mo, d)] ?? 0; }
      out.add((jMonths[mo - 1], sum));
    }
    return out;
  }

  static int sumMonthOf(Map<DateTime, int> m, DateTime today) {
    final j = toJ(today);
    var sum = 0;
    for (var d = 1; d <= jMonthLength(j.year, j.month); d++) { sum += m[fromJ(j.year, j.month, d)] ?? 0; }
    return sum;
  }

  static int sumWeekOf(Map<DateTime, int> m, DateTime today) => lastWeeks(m, today, 1).first;
}
