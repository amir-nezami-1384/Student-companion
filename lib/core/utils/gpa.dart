class GradeInput {
  const GradeInput(this.score, this.credits, {this.provisional = false});
  final double score;
  final double credits;
  final bool provisional;
}

/// محاسبه معدل وزنی: مجموع (نمره × واحد) ÷ مجموع واحدها.
class Gpa {
  static double? weighted(Iterable<GradeInput> grades, {bool includeProvisional = false}) {
    double sum = 0, credits = 0;
    for (final g in grades) {
      if (g.provisional && !includeProvisional) continue;
      sum += g.score * g.credits;
      credits += g.credits;
    }
    if (credits <= 0) return null;
    return sum / credits;
  }

  static double totalCredits(Iterable<GradeInput> grades, {bool includeProvisional = false}) {
    double c = 0;
    for (final g in grades) {
      if (g.provisional && !includeProvisional) continue;
      c += g.credits;
    }
    return c;
  }
}

String? validateScore(double? v) {
  if (v == null) return 'نمره را به‌صورت عدد وارد کنید';
  if (v < 0 || v > 20) return 'نمره باید بین ۰ تا ۲۰ باشد';
  return null;
}

String? validateCredits(double? v) {
  if (v == null) return 'تعداد واحد را به‌صورت عدد وارد کنید';
  if (v <= 0) return 'تعداد واحد باید بیشتر از صفر باشد';
  if (v > 12) return 'تعداد واحد نمی‌تواند بیشتر از ۱۲ باشد';
  return null;
}
