import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/fa.dart';
import '../../core/utils/time_utils.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/jalali_picker.dart';
import '../../data/calendar.dart';
import '../courses/slot_dialog.dart';
import 'cal_sheet.dart';

enum _View { day, week, month }

class SchedulePage extends ConsumerStatefulWidget {
  const SchedulePage({super.key});
  @override
  ConsumerState<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends ConsumerState<SchedulePage> {
  _View view = _View.day;
  DateTime sel = dateOnly(DateTime.now());

  void _move(int dir) => setState(() {
        switch (view) {
          case _View.day: sel = DateTime(sel.year, sel.month, sel.day + dir);
          case _View.week: sel = DateTime(sel.year, sel.month, sel.day + 7 * dir);
          case _View.month:
            final j = toJ(sel);
            var y = j.year, m = j.month + dir;
            if (m > 12) { m = 1; y++; }
            if (m < 1) { m = 12; y--; }
            sel = fromJ(y, m, 1);
        }
      });

  String get _title {
    final j = toJ(sel);
    switch (view) {
      case _View.day: return jDateLong(sel);
      case _View.week:
        final ws = weekStart(sel);
        return '${jDayMonth(ws)} تا ${jDayMonth(DateTime(ws.year, ws.month, ws.day + 6))}';
      case _View.month: return '${jMonths[j.month - 1]} ${fa(j.year)}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final cal = ref.watch(calendarDataProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('برنامه'), actions: [
        TextButton.icon(onPressed: () => setState(() => sel = dateOnly(DateTime.now())), icon: const Icon(Icons.today_rounded), label: const Text('امروز')),
      ]),
      floatingActionButton: FloatingActionButton.extended(onPressed: () => _add(context), icon: const Icon(Icons.add), label: const Text('افزودن')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SegmentedButton<_View>(
            segments: const [
              ButtonSegment(value: _View.day, label: Text('روزانه')),
              ButtonSegment(value: _View.week, label: Text('هفتگی')),
              ButtonSegment(value: _View.month, label: Text('ماهانه')),
            ],
            selected: {view},
            onSelectionChanged: (s) => setState(() => view = s.first),
          ),
        ),
        Row(children: [
          IconButton(onPressed: () => _move(-1), icon: const Icon(Icons.chevron_right_rounded)),
          Expanded(child: Center(child: Text(_title, style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w700)))),
          IconButton(onPressed: () => _move(1), icon: const Icon(Icons.chevron_left_rounded)),
        ]),
        Expanded(child: asyncBody(cal, (d) => switch (view) {
              _View.day => _list(d, [sel]),
              _View.week => _list(d, [for (var i = 0; i < 7; i++) DateTime(weekStart(sel).year, weekStart(sel).month, weekStart(sel).day + i)]),
              _View.month => _month(d),
            })),
      ]),
    );
  }

  Widget _list(CalendarData d, List<DateTime> days) {
    final multi = days.length > 1;
    final all = [for (final day in days) (day, d.itemsOn(day))];
    if (all.every((e) => e.$2.isEmpty)) {
      return EmptyState(icon: Icons.event_note_rounded, title: multi ? 'این هفته برنامه‌ای ندارید' : 'برای این روز برنامه‌ای ثبت نشده', message: 'با دکمه «افزودن» کلاس، امتحان، تکلیف یا رویداد ثبت کنید.');
    }
    return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 90), children: [
      for (final e in all) ...[
        if (multi)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 12, 4, 6),
            child: Row(children: [
              Text('${jWeekdays[weekdayIndex(e.$1)]} ${jDayMonth(e.$1)}', style: TextStyle(fontWeight: FontWeight.w800, color: sameDay(e.$1, DateTime.now()) ? context.cs.primary : null)),
              if (sameDay(e.$1, DateTime.now())) const Padding(padding: EdgeInsets.only(right: 8), child: Chip2('امروز', color: AppColors.purple)),
            ]),
          ),
        if (multi && e.$2.isEmpty) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('—', style: TextStyle(color: context.muted))),
        for (final it in e.$2) Padding(padding: const EdgeInsets.only(bottom: 8), child: _tile(it)),
      ],
    ]);
  }

  Widget _tile(CalItem it) {
    final done = it.ref is dynamic && it.kind == CalKind.task && (it.ref as dynamic).done == true;
    return AppCard(
      padding: const EdgeInsets.all(12),
      onTap: () => showCalItemSheet(context, ref, it),
      child: Row(children: [
        SizedBox(width: 56, child: Column(children: [
          Text(hm(it.start), style: const TextStyle(fontWeight: FontWeight.w700)),
          if (it.kind != CalKind.task) Text(hm(it.end), style: TextStyle(fontSize: 12, color: context.muted)),
        ])),
        Container(width: 5, height: 42, margin: const EdgeInsets.symmetric(horizontal: 8), decoration: BoxDecoration(color: it.color, borderRadius: BorderRadius.circular(4))),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(it.title, style: TextStyle(fontWeight: FontWeight.w700, decoration: done ? TextDecoration.lineThrough : null)),
          if (it.subtitle.isNotEmpty) Text(it.subtitle, style: TextStyle(fontSize: 12, color: context.muted), maxLines: 1, overflow: TextOverflow.ellipsis),
        ])),
        Chip2(kindLabel(it.kind), color: it.color),
      ]),
    );
  }

  Widget _month(CalendarData d) {
    final j = toJ(sel);
    final len = jMonthLength(j.year, j.month);
    final markers = <DateTime, List<Color>>{};
    for (var i = 1; i <= len; i++) {
      final day = fromJ(j.year, j.month, i);
      final items = d.itemsOn(day);
      if (items.isNotEmpty) markers[day] = items.map((e) => e.color).toSet().toList();
    }
    final items = d.itemsOn(sel);
    return ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 90), children: [
      AppCard(padding: const EdgeInsets.all(8), child: JalaliMonthGrid(year: j.year, month: j.month, selected: sel, markers: markers, onSelect: (x) => setState(() => sel = x))),
      const SizedBox(height: 12),
      Text(jDateLong(sel), style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      if (items.isEmpty) Padding(padding: const EdgeInsets.all(16), child: Text('برنامه‌ای برای این روز نیست.', style: TextStyle(color: context.muted))),
      for (final it in items) Padding(padding: const EdgeInsets.only(bottom: 8), child: _tile(it)),
    ]);
  }

  void _add(BuildContext context) {
    final dateQ = 'date=${sel.millisecondsSinceEpoch}';
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          _opt(c, Icons.school_rounded, 'کلاس (برنامه هفتگی)', AppColors.purple, () async {
            Navigator.pop(c);
            final courses = await ref.read(coursesProvider.future);
            if (!context.mounted) return;
            if (courses.isEmpty) {
              showMsg(context, 'ابتدا یک درس ثبت کنید.');
              context.push('/course-form');
              return;
            }
            final pick = await showDialog<int>(
              context: context,
              builder: (c2) => SimpleDialog(title: const Text('کدام درس؟'), children: [
                for (final co in courses) SimpleDialogOption(onPressed: () => Navigator.pop(c2, co.id), child: Row(children: [CircleAvatar(radius: 7, backgroundColor: Color(co.color)), const SizedBox(width: 10), Text(co.name)])),
              ]),
            );
            if (pick != null && context.mounted) showSlotDialog(context, ref, course: courses.firstWhere((x) => x.id == pick));
          }),
          _opt(c, Icons.quiz_rounded, 'امتحان', AppColors.pink, () { Navigator.pop(c); context.push('/exam-form?$dateQ'); }),
          _opt(c, Icons.assignment_rounded, 'تکلیف', AppColors.yellow, () { Navigator.pop(c); context.push('/task-form?$dateQ'); }),
          _opt(c, Icons.event_rounded, 'رویداد شخصی', AppColors.green, () { Navigator.pop(c); context.push('/event-form?$dateQ'); }),
        ]),
      ),
    );
  }

  Widget _opt(BuildContext c, IconData i, String t, Color col, VoidCallback f) => ListTile(
        leading: CircleAvatar(backgroundColor: tint(col, 0.2), child: Icon(i, color: col)),
        title: Text(t),
        onTap: f,
      );
}
