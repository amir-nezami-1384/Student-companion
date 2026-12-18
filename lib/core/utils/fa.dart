import 'dart:math';
import 'package:shamsi_date/shamsi_date.dart';

const _faDigits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];

/// تبدیل ارقام لاتین به فارسی برای نمایش.
String fa(Object? v) {
  final s = '${v ?? ''}';
  final b = StringBuffer();
  for (final c in s.runes) {
    if (c >= 48 && c <= 57) {
      b.write(_faDigits[c - 48]);
    } else {
      b.writeCharCode(c);
    }
  }
  return b.toString();
}

/// تبدیل ارقام فارسی/عربی ورودی کاربر به لاتین.
String toLatinDigits(String s) {
  final b = StringBuffer();
  for (final c in s.runes) {
    if (c >= 0x06F0 && c <= 0x06F9) {
      b.write(c - 0x06F0);
    } else if (c >= 0x0660 && c <= 0x0669) {
      b.write(c - 0x0660);
    } else if (c == 0x066B || c == 0x060C || c == 0x2C) {
      b.write('.');
    } else {
      b.writeCharCode(c);
    }
  }
  return b.toString().trim();
}

double? parseNum(String? s) => s == null ? null : double.tryParse(toLatinDigits(s));
int? parseIntFa(String? s) => s == null ? null : int.tryParse(toLatinDigits(s));

String two(int n) => n.toString().padLeft(2, '0');

const jMonths = ['فروردین', 'اردیبهشت', 'خرداد', 'تیر', 'مرداد', 'شهریور', 'مهر', 'آبان', 'آذر', 'دی', 'بهمن', 'اسفند'];
const jWeekdays = ['شنبه', 'یکشنبه', 'دوشنبه', 'سه‌شنبه', 'چهارشنبه', 'پنجشنبه', 'جمعه'];
const jWeekdaysShort = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];

/// شماره روز هفته شمسی: شنبه = ۰ ... جمعه = ۶
int weekdayIndex(DateTime d) => (d.weekday + 1) % 7;
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

Jalali toJ(DateTime d) => Jalali.fromDateTime(d);
DateTime fromJ(int y, int m, int d) => Jalali(y, m, d).toDateTime();

int jMonthLength(int y, int m) {
  if (m <= 6) return 31;
  if (m <= 11) return 30;
  return Jalali(y, 1, 1).isLeapYear() ? 30 : 29;
}

String jDate(DateTime d) {
  final j = toJ(d);
  return fa('${j.year}/${two(j.month)}/${two(j.day)}');
}

String jDateLong(DateTime d) {
  final j = toJ(d);
  return '${jWeekdays[weekdayIndex(d)]} ${fa(j.day)} ${jMonths[j.month - 1]} ${fa(j.year)}';
}

String jDayMonth(DateTime d) {
  final j = toJ(d);
  return '${fa(j.day)} ${jMonths[j.month - 1]}';
}

String hm(DateTime d) => fa('${two(d.hour)}:${two(d.minute)}');
String minToHm(int m) => fa('${two(m ~/ 60)}:${two(m % 60)}');
String jDateTime(DateTime d) => '${jDate(d)}  ${hm(d)}';

String durationText(int seconds) {
  if (seconds <= 0) return '۰ دقیقه';
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  if (h == 0 && m == 0) return 'کمتر از یک دقیقه';
  if (h == 0) return '${fa(m)} دقیقه';
  if (m == 0) return '${fa(h)} ساعت';
  return '${fa(h)} ساعت و ${fa(m)} دقیقه';
}

String countdownText(DateTime target, {DateTime? now}) {
  final d = target.difference(now ?? DateTime.now());
  if (d.isNegative) return 'گذشته';
  if (d.inDays >= 1) {
    final h = d.inHours % 24;
    return h == 0 ? '${fa(d.inDays)} روز مانده' : '${fa(d.inDays)} روز و ${fa(h)} ساعت مانده';
  }
  if (d.inHours >= 1) return '${fa(d.inHours)} ساعت و ${fa(d.inMinutes % 60)} دقیقه مانده';
  return '${fa(max(d.inMinutes, 1))} دقیقه مانده';
}

String fmtNum(double v, {int digits = 2}) => fa(v.toStringAsFixed(digits));
