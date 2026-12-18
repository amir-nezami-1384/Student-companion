import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../utils/fa.dart';

/// شبکه ماه شمسی (شنبه تا جمعه، راست‌چین) با نشانگر رنگی برای روزهای دارای رویداد.
class JalaliMonthGrid extends StatelessWidget {
  const JalaliMonthGrid({super.key, required this.year, required this.month, required this.selected, required this.onSelect, this.markers = const {}, this.minDate, this.maxDate});
  final int year, month;
  final DateTime? selected;
  final ValueChanged<DateTime> onSelect;
  final Map<DateTime, List<Color>> markers;
  final DateTime? minDate, maxDate;

  @override
  Widget build(BuildContext context) {
    final first = fromJ(year, month, 1);
    final offset = weekdayIndex(first);
    final len = jMonthLength(year, month);
    final today = dateOnly(DateTime.now());
    final cells = <Widget>[
      for (final w in jWeekdaysShort)
        Center(child: Text(w, style: TextStyle(color: context.muted, fontWeight: FontWeight.w700))),
      for (var i = 0; i < offset; i++) const SizedBox(),
    ];
    for (var d = 1; d <= len; d++) {
      final date = fromJ(year, month, d);
      final isSel = selected != null && sameDayOf(selected!, date);
      final isToday = sameDayOf(today, date);
      final disabled = (minDate != null && date.isBefore(dateOnly(minDate!))) || (maxDate != null && date.isAfter(dateOnly(maxDate!)));
      final dots = markers[date] ?? const <Color>[];
      final isFri = weekdayIndex(date) == 6;
      cells.add(GestureDetector(
        onTap: disabled ? null : () => onSelect(date),
        child: Container(
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: isSel ? context.cs.primary : null,
            shape: BoxShape.circle,
            border: isToday && !isSel ? Border.all(color: context.cs.primary, width: 1.5) : null,
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(fa(d), style: TextStyle(
              fontWeight: isSel || isToday ? FontWeight.w800 : FontWeight.w500,
              color: isSel ? context.cs.onPrimary : disabled ? context.muted.withAlpha(60) : isFri ? Colors.redAccent : context.cs.onSurface,
            )),
            SizedBox(
              height: 6,
              child: dots.isEmpty
                  ? null
                  : Row(mainAxisSize: MainAxisSize.min, children: [
                      for (final c in dots.take(3))
                        Container(width: 5, height: 5, margin: const EdgeInsets.symmetric(horizontal: 1), decoration: BoxDecoration(color: isSel ? context.cs.onPrimary : c, shape: BoxShape.circle)),
                    ]),
            ),
          ]),
        ),
      ));
    }
    return GridView.count(crossAxisCount: 7, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), children: cells);
  }
}

bool sameDayOf(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

Future<DateTime?> pickJalaliDate(BuildContext context, {DateTime? initial, DateTime? first, DateTime? last}) =>
    showDialog<DateTime>(context: context, builder: (_) => _JalaliPickerDialog(initial: dateOnly(initial ?? DateTime.now()), first: first, last: last));

class _JalaliPickerDialog extends StatefulWidget {
  const _JalaliPickerDialog({required this.initial, this.first, this.last});
  final DateTime initial;
  final DateTime? first, last;
  @override
  State<_JalaliPickerDialog> createState() => _JalaliPickerDialogState();
}

class _JalaliPickerDialogState extends State<_JalaliPickerDialog> {
  late int vy, vm;
  late DateTime sel;

  @override
  void initState() {
    super.initState();
    sel = widget.initial;
    final j = toJ(sel);
    vy = j.year;
    vm = j.month;
  }

  void _shift(int delta) => setState(() {
        vm += delta;
        if (vm > 12) { vm = 1; vy++; }
        if (vm < 1) { vm = 12; vy--; }
      });

  @override
  Widget build(BuildContext context) {
    final curY = toJ(DateTime.now()).year;
    final years = {for (var y = curY - 10; y <= curY + 10; y++) y, vy}.toList()..sort();
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(jDateLong(sel), style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Row(children: [
            IconButton(onPressed: () => _shift(-1), icon: const Icon(Icons.chevron_right), tooltip: 'ماه قبل'),
            Expanded(
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                DropdownButton<int>(
                  value: vm,
                  underline: const SizedBox(),
                  items: [for (var i = 1; i <= 12; i++) DropdownMenuItem(value: i, child: Text(jMonths[i - 1]))],
                  onChanged: (v) => setState(() => vm = v ?? vm),
                ),
                const SizedBox(width: 8),
                DropdownButton<int>(
                  value: vy,
                  underline: const SizedBox(),
                  items: [for (final y in years) DropdownMenuItem(value: y, child: Text(fa(y)))],
                  onChanged: (v) => setState(() => vy = v ?? vy),
                ),
              ]),
            ),
            IconButton(onPressed: () => _shift(1), icon: const Icon(Icons.chevron_left), tooltip: 'ماه بعد'),
          ]),
          SizedBox(
            width: 320,
            child: JalaliMonthGrid(year: vy, month: vm, selected: sel, minDate: widget.first, maxDate: widget.last, onSelect: (d) => setState(() => sel = d)),
          ),
          Row(children: [
            TextButton(onPressed: () { final t = dateOnly(DateTime.now()); final j = toJ(t); setState(() { sel = t; vy = j.year; vm = j.month; }); }, child: const Text('امروز')),
            const Spacer(),
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('انصراف')),
            FilledButton(onPressed: () => Navigator.pop(context, sel), child: const Text('تأیید')),
          ]),
        ]),
      ),
    );
  }
}
