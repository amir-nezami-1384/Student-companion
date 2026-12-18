import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/fa.dart';
import '../../core/utils/gpa.dart';
import '../../core/widgets/common.dart';
import '../../data/models.dart';
import 'stats_calc.dart';

class StatsPage extends ConsumerStatefulWidget {
  const StatsPage({super.key});
  @override
  ConsumerState<StatsPage> createState() => _S();
}

class _S extends ConsumerState<StatsPage> {
  String period = 'day';

  String _hours(double sec) => sec >= 3600 ? fa((sec / 3600).toStringAsFixed(1)) : fa((sec / 60).round());

  @override
  Widget build(BuildContext context) {
    final sessions = ref.watch(sessionsProvider).valueOrNull ?? const <StudySession>[];
    final tasks = ref.watch(tasksProvider).valueOrNull ?? const <Task>[];
    final sems = ref.watch(semestersProvider).valueOrNull ?? const <Semester>[];
    final grades = ref.watch(gradesProvider).valueOrNull ?? const <GradeEntry>[];
    final courses = ref.watch(coursesProvider).valueOrNull ?? const <Course>[];
    final goalSec = ref.watch(settingsProvider).dailyGoalMin * 60;
    final today = DateTime.now();
    final m = StatsCalc.byDay(sessions);
    final todaySec = StatsCalc.sumOn(m, today);
    final weekSec = StatsCalc.sumWeekOf(m, today);
    final monthSec = StatsCalc.sumMonthOf(m, today);

    List<double> vals;
    List<String> labels;
    switch (period) {
      case 'week':
        vals = StatsCalc.lastWeeks(m, today, 8).map((e) => e.toDouble()).toList();
        labels = [for (var i = 7; i >= 0; i--) i == 0 ? 'این هفته' : '${fa(i)} هفته پیش'];
      case 'month':
        final r = StatsCalc.lastMonths(m, today, 6);
        vals = r.map((e) => e.$2.toDouble()).toList();
        labels = r.map((e) => e.$1).toList();
      default:
        vals = StatsCalc.lastDays(m, today, 7).map((e) => e.toDouble()).toList();
        labels = [for (var i = 6; i >= 0; i--) jWeekdaysShort[weekdayIndex(DateTime(today.year, today.month, today.day - i))]];
    }

    final trend = StatsCalc.lastDays(m, today, 30);
    final hasStudy = sessions.isNotEmpty;

    // تکالیف
    final done = tasks.where((t) => t.done).length;
    final doneWeek = tasks.where((t) => t.done && t.completedAt != null && today.difference(t.completedAt!).inDays < 7).length;
    final doneMonth = tasks.where((t) => t.done && t.completedAt != null && today.difference(t.completedAt!).inDays < 30).length;
    final overdue = tasks.where((t) => t.overdue).length;

    // اهداف
    final last7 = StatsCalc.lastDays(m, today, 7);
    final goalDays = goalSec == 0 ? 0 : last7.where((v) => v >= goalSec).length;

    // سهم دروس (۳۰ روز اخیر)
    final byCourse = <int?, int>{};
    for (final s in sessions.where((s) => today.difference(s.startedAt).inDays < 30)) { byCourse[s.courseId] = (byCourse[s.courseId] ?? 0) + s.durationSec; }
    final cm = {for (final c in courses) c.id!: c};
    final share = byCourse.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    // معدل
    final cur = sems.where((s) => s.isCurrent).firstOrNull;
    List<GradeInput> gi(Iterable<GradeEntry> g) => g.map((e) => GradeInput(e.score, e.credits, provisional: e.provisional)).toList();
    final curGpa = cur == null ? null : Gpa.weighted(gi(grades.where((g) => g.semesterId == cur.id)));
    final cumGpa = Gpa.weighted(gi(grades));
    final termVals = <double>[], termLabels = <String>[];
    for (final s in sems.reversed) {
      final v = Gpa.weighted(gi(grades.where((g) => g.semesterId == s.id)));
      if (v != null) { termVals.add(v); termLabels.add(s.title.length > 9 ? '${s.title.substring(0, 9)}…' : s.title); }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('آمار و گزارش‌ها')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 32), children: [
        Row(children: [
          _stat(context, 'امروز', durationText(todaySec), AppColors.purple),
          const SizedBox(width: 8),
          _stat(context, 'این هفته', durationText(weekSec), AppColors.green),
          const SizedBox(width: 8),
          _stat(context, 'این ماه', durationText(monthSec), AppColors.pink),
        ]),
        const SectionTitle('ساعات مطالعه'),
        AppCard(child: Column(children: [
          SegmentedButton<String>(
            segments: const [ButtonSegment(value: 'day', label: Text('روزانه')), ButtonSegment(value: 'week', label: Text('هفتگی')), ButtonSegment(value: 'month', label: Text('ماهانه'))],
            selected: {period},
            onSelectionChanged: (v) => setState(() => period = v.first),
          ),
          const SizedBox(height: 14),
          if (!hasStudy)
            Padding(padding: const EdgeInsets.all(20), child: Column(children: [Icon(Icons.bar_chart_rounded, size: 40, color: context.muted), const SizedBox(height: 8), const Text('هنوز جلسه مطالعه‌ای ثبت نشده'), TextButton(onPressed: () => context.push('/study'), child: const Text('شروع مطالعه'))]))
          else ...[
            SimpleBarChart(values: vals, labels: labels, valueLabel: (v) => _hours(v), highlightLast: true),
            Align(alignment: Alignment.centerRight, child: Text(period == 'day' ? 'مقادیر به ساعت (یا دقیقه برای مقادیر کمتر از یک ساعت)' : 'مقادیر به ساعت', style: TextStyle(fontSize: 11, color: context.muted))),
          ],
        ])),
        const SectionTitle('روند مطالعه (۳۰ روز اخیر)'),
        AppCard(
          child: !hasStudy || trend.every((v) => v == 0)
              ? Padding(padding: const EdgeInsets.all(20), child: Center(child: Text('برای نمایش روند، چند جلسه مطالعه ثبت کنید.', style: TextStyle(color: context.muted))))
              : SizedBox(
                  height: 160,
                  child: LineChart(LineChartData(
                    minY: 0,
                    gridData: const FlGridData(show: false),
                    titlesData: const FlTitlesData(show: false),
                    borderData: FlBorderData(show: false),
                    lineTouchData: const LineTouchData(enabled: false),
                    lineBarsData: [
                      LineChartBarData(
                        spots: [for (var i = 0; i < trend.length; i++) FlSpot(i.toDouble(), trend[i] / 3600)],
                        isCurved: true, barWidth: 3, color: context.cs.primary,
                        dotData: const FlDotData(show: false),
                        belowBarData: BarAreaData(show: true, color: tint(context.cs.primary, 0.15)),
                      ),
                    ],
                  )),
                ),
        ),
        if (share.isNotEmpty) ...[
          const SectionTitle('سهم دروس از مطالعه (۳۰ روز اخیر)'),
          AppCard(child: Column(children: [
            for (final e in share.take(6))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(children: [
                  Container(width: 10, height: 10, decoration: BoxDecoration(color: e.key != null && cm[e.key] != null ? Color(cm[e.key]!.color) : context.muted, shape: BoxShape.circle)),
                  const SizedBox(width: 8),
                  Expanded(child: Text(e.key != null && cm[e.key] != null ? cm[e.key]!.name : 'بدون درس')),
                  Text(durationText(e.value), style: TextStyle(color: context.muted, fontSize: 12)),
                ]),
              ),
          ])),
        ],
        const SectionTitle('اهداف مطالعه'),
        AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('هدف روزانه: ${durationText(goalSec)}', style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: goalSec == 0 ? 0.0 : (todaySec / goalSec).clamp(0.0, 1.0).toDouble(), minHeight: 10)),
          const SizedBox(height: 6),
          Text('پیشرفت امروز: ${fa(goalSec == 0 ? 0 : (todaySec * 100 / goalSec).round().clamp(0, 100))}٪', style: TextStyle(color: context.muted, fontSize: 12)),
          const SizedBox(height: 10),
          Text('در ۷ روز اخیر ${fa(goalDays)} روز به هدف رسیده‌اید (${fa((goalDays * 100 / 7).round())}٪).'),
        ])),
        const SectionTitle('تکالیف'),
        Row(children: [
          _stat(context, 'انجام‌شده کل', fa(done), AppColors.green),
          const SizedBox(width: 8),
          _stat(context, '۷ روز اخیر', fa(doneWeek), AppColors.blue),
          const SizedBox(width: 8),
          _stat(context, '۳۰ روز اخیر', fa(doneMonth), AppColors.purple),
        ]),
        const SizedBox(height: 8),
        AppCard(child: Text(tasks.isEmpty ? 'هنوز تکلیفی ثبت نشده.' : 'از ${fa(tasks.length)} تکلیف، ${fa((done * 100 / tasks.length).round())}٪ انجام شده است${overdue > 0 ? ' و ${fa(overdue)} تکلیف عقب‌افتاده دارید' : ''}.')),
        const SectionTitle('معدل'),
        Row(children: [
          _stat(context, 'معدل ترم جاری', curGpa == null ? '—' : fmtNum(curGpa), AppColors.yellow),
          const SizedBox(width: 8),
          _stat(context, 'معدل کل', cumGpa == null ? '—' : fmtNum(cumGpa), AppColors.pink),
        ]),
        const SizedBox(height: 8),
        AppCard(
          child: termVals.length < 2
              ? Text('برای مقایسه ترم‌ها حداقل نمره دو ترم را ثبت کنید.', style: TextStyle(color: context.muted))
              : SimpleBarChart(values: termVals, labels: termLabels, valueLabel: (v) => fmtNum(v), color: AppColors.purple, highlightLast: true),
        ),
      ]),
    );
  }

  Widget _stat(BuildContext c, String label, String value, Color color) => Expanded(
        child: AppCard(
          color: tint(color, c.dark ? 0.18 : 0.14),
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: TextStyle(fontSize: 11, color: c.muted)),
            const SizedBox(height: 4),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          ]),
        ),
      );
}
