class TimeBlock {
  const TimeBlock(this.label, this.start, this.end);
  final String label;
  final DateTime start;
  final DateTime end;
}

bool timesOverlap(DateTime a1, DateTime a2, DateTime b1, DateTime b2) => a1.isBefore(b2) && b1.isBefore(a2);

/// بازه‌های هفتگی بر حسب دقیقه (برای کلاس‌ها).
bool minutesOverlap(int s1, int e1, int s2, int e2) => s1 < e2 && s2 < e1;

List<TimeBlock> findConflicts(TimeBlock candidate, Iterable<TimeBlock> existing) =>
    existing.where((e) => timesOverlap(candidate.start, candidate.end, e.start, e.end)).toList();
