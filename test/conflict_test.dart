import 'package:flutter_test/flutter_test.dart';
import 'package:student_companion/core/utils/conflict.dart';

void main() {
  final d = DateTime(2024, 3, 20);
  DateTime t(int h, [int m = 0]) => DateTime(d.year, d.month, d.day, h, m);

  test('تداخل واقعی', () {
    expect(timesOverlap(t(8), t(10), t(9), t(11)), isTrue);
    expect(timesOverlap(t(8), t(12), t(9), t(10)), isTrue);
  });
  test('بازه‌های مجاور تداخل نیستند', () {
    expect(timesOverlap(t(8), t(10), t(10), t(12)), isFalse);
    expect(timesOverlap(t(10), t(12), t(8), t(10)), isFalse);
  });
  test('بازه‌های جدا', () => expect(timesOverlap(t(8), t(9), t(10), t(11)), isFalse));
  test('minutesOverlap', () {
    expect(minutesOverlap(480, 600, 540, 660), isTrue);
    expect(minutesOverlap(480, 600, 600, 660), isFalse);
  });
  test('findConflicts', () {
    final c = findConflicts(TimeBlock('x', t(9), t(11)), [TimeBlock('a', t(8), t(9, 30)), TimeBlock('b', t(11), t(12)), TimeBlock('c', t(10), t(10, 30))]);
    expect(c.map((e) => e.label), ['a', 'c']);
  });
}
