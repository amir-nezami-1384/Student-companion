import 'package:flutter_test/flutter_test.dart';
import 'package:student_companion/core/utils/gpa.dart';

void main() {
  test('معدل وزنی: مجموع(نمره×واحد) ÷ مجموع واحد', () {
    final g = [const GradeInput(18, 3), const GradeInput(14, 2), const GradeInput(20, 1)];
    // (54 + 28 + 20) / 6 = 17.0
    expect(Gpa.weighted(g), closeTo(17.0, 1e-9));
  });

  test('بدون نمره → null', () => expect(Gpa.weighted(const []), isNull));

  test('نمره موقت در معدل قطعی نیست ولی در احتمالی هست', () {
    final g = [const GradeInput(16, 3), const GradeInput(20, 3, provisional: true)];
    expect(Gpa.weighted(g), closeTo(16, 1e-9));
    expect(Gpa.weighted(g, includeProvisional: true), closeTo(18, 1e-9));
    expect(Gpa.totalCredits(g), 3);
    expect(Gpa.totalCredits(g, includeProvisional: true), 6);
  });

  test('معدل کل ترم‌ها با وزن واحد (نه میانگین ساده معدل ترم‌ها)', () {
    final t1 = [const GradeInput(10, 1)];
    final t2 = [const GradeInput(20, 3)];
    expect(Gpa.weighted([...t1, ...t2]), closeTo(17.5, 1e-9));
  });

  test('اعتبارسنجی نمره و واحد', () {
    expect(validateScore(21), isNotNull);
    expect(validateScore(-1), isNotNull);
    expect(validateScore(null), isNotNull);
    expect(validateScore(0), isNull);
    expect(validateScore(20), isNull);
    expect(validateCredits(0), isNotNull);
    expect(validateCredits(13), isNotNull);
    expect(validateCredits(3), isNull);
  });
}
