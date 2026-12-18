import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/fa.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_widgets.dart';
import '../../data/calendar.dart';
import '../../data/models.dart';
import '../schedule/cal_sheet.dart';
import '../study/timer_controller.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});
  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _firstRun());
  }

  Future<void> _firstRun() async {
    final s = ref.read(settingsProvider);
    if (s.askedName || !mounted) return;
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('خوش آمدی 👋'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('دوست داری چه صدایت کنیم؟ (اختیاری)'),
          const SizedBox(height: 12),
          TextField(controller: ctrl, decoration: inputDeco(c, 'نام شما')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, ''), child: const Text('بعداً')),
          FilledButton(onPressed: () => Navigator.pop(c, ctrl.text.trim()), child: const Text('ذخیره')),
        ],
      ),
    );
    final n = ref.read(settingsProvider.notifier);
    await n.put('askedName', true);
    if (name != null && name.isNotEmpty) await n.put('name', name);
    if (!mounted) return;
    // درخواست مجوز اعلان (Android 13+)
    await ref.read(notifProvider).requestPermission();
  }

  String _greeting(String name) {
    final h = DateTime.now().hour;
    final g = h < 5 ? 'شب بخیر' : h < 12 ? 'صبح بخیر' : h < 17 ? 'ظهر بخیر' : h < 20 ? 'عصر بخیر' : 'شب بخیر';
    return name.isEmpty ? g : '$g، $name';
  }

  @override
  Widget build(BuildContext context) {
    final cal = ref.watch(calendarDataProvider);
    final sessions = ref.watch(sessionsProvider);
    final s = ref.watch(settingsProvider);
    final timer = ref.watch(timerProvider);
    final now = DateTime.now();
    final todaySec = sessions.maybeWhen(
      data: (l) => l.where((e) => sameDayD(e.startedAt, now)).fold<int>(0, (a, e) => a + e.durationSec),
      orElse: () => 0,
    );
    final goalSec = s.dailyGoalMin * 60;
    final progress = goalSec == 0 ? 0.0 : (todaySec / goalSec).clamp(0.0, 1.0).toDouble();

    return Scaffold(
      body: SafeArea(
        child: asyncBody(cal, (d) {
          final today = d.itemsOn(now).where((e) => e.kind == CalKind.cls).toList();
          final next = d.nextClass(now);
          final tasks = d.tasks.where((t) => !t.done).toList()..sort((a, b) => a.dueAt.compareTo(b.dueAt));
          final exams = d.exams.where((e) => e.endAt.isAfter(now)).toList()..sort((a, b) => a.examAt.compareTo(b.examAt));
          final cm = d.courseMap;
          return ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 24), children: [
            // سربرگ
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [AppColors.purple, Color(0xFF5B8DE0)], begin: Alignment.topRight, end: Alignment.bottomLeft),
                borderRadius: BorderRadius.circular(26),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_greeting(s.userName), style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(jDateLong(now), style: const TextStyle(color: Colors.white70)),
                const SizedBox(height: 16),
                Row(children: [
                  Text('مطالعه امروز: ${durationText(todaySec)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                  const Spacer(),
                  Text('هدف ${durationText(goalSec)}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ]),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(value: progress, minHeight: 9, backgroundColor: Colors.white24, valueColor: const AlwaysStoppedAnimation(AppColors.yellow)),
                ),
                const SizedBox(height: 6),
                Text('${fa((progress * 100).round())}٪ از هدف روزانه', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                if (timer.active) ...[
                  const SizedBox(height: 10),
                  InkWell(onTap: () => context.push('/study'), child: const Chip2('یک جلسه مطالعه در حال انجام است', color: Colors.white, icon: Icons.timer_rounded)),
                ],
              ]),
            ),
            // دسترسی سریع
            const SectionTitle('دسترسی سریع'),
            Row(children: [
              _quick(context, Icons.add_task_rounded, 'ثبت تکلیف', AppColors.pink, () => context.push('/task-form')),
              _quick(context, Icons.sticky_note_2_rounded, 'یادداشت', AppColors.yellow, () => context.push('/note-form')),
              _quick(context, Icons.timer_rounded, 'شروع مطالعه', AppColors.green, () => context.push('/study')),
              _quick(context, Icons.menu_book_rounded, 'ثبت درس', AppColors.blue, () => context.push('/course-form')),
            ]),
            // کلاس بعدی
            const SectionTitle('کلاس بعدی'),
            if (next == null)
              AppCard(child: Row(children: [Icon(Icons.event_busy_rounded, color: context.muted), const SizedBox(width: 12), const Expanded(child: Text('کلاسی در ۷ روز آینده ثبت نشده است.'))]))
            else
              _classCard(context, next, now),
            if (today.length > (next != null && sameDayD(next.start, now) ? 1 : 0)) ...[
              const SectionTitle('کلاس‌های امروز'),
              for (final it in today) Padding(padding: const EdgeInsets.only(bottom: 8), child: _itemRow(context, it)),
            ] else if (today.isEmpty && next != null)
              const SizedBox(),
            // تکالیف
            SectionTitle('تکالیف باقی‌مانده (${fa(tasks.length)})', action: 'همه', onAction: () => context.push('/tasks')),
            if (tasks.isEmpty)
              AppCard(child: Row(children: [const Icon(Icons.celebration_rounded, color: AppColors.green), const SizedBox(width: 12), const Expanded(child: Text('تکلیف باز نداری. عالی!'))]))
            else
              for (final t in tasks.take(3)) Padding(padding: const EdgeInsets.only(bottom: 8), child: _taskRow(context, t, cm[t.courseId])),
            // امتحانات
            SectionTitle('امتحانات نزدیک', action: 'همه', onAction: () => context.push('/exams')),
            if (exams.isEmpty)
              AppCard(child: Row(children: [Icon(Icons.event_available_rounded, color: context.muted), const SizedBox(width: 12), const Expanded(child: Text('امتحان آینده‌ای ثبت نشده است.'))]))
            else
              for (final e in exams.take(3)) Padding(padding: const EdgeInsets.only(bottom: 8), child: _examRow(context, e, cm[e.courseId])),
            // بخش‌های دیگر
            const SectionTitle('بخش‌های دیگر'),
            Wrap(spacing: 8, runSpacing: 8, children: [
              _pill(context, Icons.task_alt_rounded, 'تکالیف', '/tasks'),
              _pill(context, Icons.quiz_rounded, 'امتحانات', '/exams'),
              _pill(context, Icons.calculate_rounded, 'معدل', '/gpa'),
              _pill(context, Icons.timer_rounded, 'مطالعه', '/study'),
              _pill(context, Icons.sticky_note_2_rounded, 'یادداشت‌ها', '/notes'),
            ]),
          ]);
        }),
      ),
    );
  }

  Widget _quick(BuildContext c, IconData i, String t, Color col, VoidCallback f) => Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: AppCard(
            onTap: f,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
            child: Column(children: [
              Container(width: 44, height: 44, decoration: BoxDecoration(color: tint(col, 0.2), shape: BoxShape.circle), child: Icon(i, color: col)),
              const SizedBox(height: 8),
              Text(t, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
        ),
      );

  Widget _pill(BuildContext c, IconData i, String t, String route) => ActionChip(
        avatar: Icon(i, size: 18, color: c.cs.primary),
        label: Text(t),
        onPressed: () => c.push(route),
      );

  Widget _classCard(BuildContext c, CalItem it, DateTime now) {
    final ongoing = it.start.isBefore(now) && it.end.isAfter(now);
    final when = sameDayD(it.start, now) ? 'امروز' : jWeekdays[weekdayIndex(it.start)];
    return AppCard(
      color: tint(it.color, c.dark ? 0.22 : 0.16),
      onTap: () => showCalItemSheet(c, ref, it),
      child: Row(children: [
        Container(width: 6, height: 52, decoration: BoxDecoration(color: it.color, borderRadius: BorderRadius.circular(4))),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(it.title, style: c.tt.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text('$when • ${hm(it.start)} تا ${hm(it.end)}', style: TextStyle(color: c.muted)),
          if (it.subtitle.isNotEmpty) Text(it.subtitle, style: TextStyle(color: c.muted, fontSize: 12)),
        ])),
        Chip2(ongoing ? 'در حال برگزاری' : countdownText(it.start, now: now), color: it.color),
      ]),
    );
  }

  Widget _itemRow(BuildContext c, CalItem it) => AppCard(
        padding: const EdgeInsets.all(12),
        onTap: () => showCalItemSheet(c, ref, it),
        child: Row(children: [
          Container(width: 5, height: 36, decoration: BoxDecoration(color: it.color, borderRadius: BorderRadius.circular(4))),
          const SizedBox(width: 10),
          Expanded(child: Text(it.title, style: const TextStyle(fontWeight: FontWeight.w600))),
          Text('${hm(it.start)} - ${hm(it.end)}', style: TextStyle(color: c.muted, fontSize: 12)),
        ]),
      );

  Widget _taskRow(BuildContext c, Task t, Course? course) {
    final color = t.overdue ? Colors.redAccent : (t.dueAt.difference(DateTime.now()).inHours < 48 ? AppColors.yellow : AppColors.green);
    return AppCard(
      padding: const EdgeInsets.all(12),
      onTap: () => c.push('/task-form', extra: t),
      child: Row(children: [
        Icon(Icons.assignment_rounded, color: course == null ? c.muted : Color(course.color)),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t.title, style: const TextStyle(fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
          if (course != null) Text(course.name, style: TextStyle(color: c.muted, fontSize: 12)),
        ])),
        Chip2(t.overdue ? 'عقب‌افتاده' : countdownText(t.dueAt), color: color),
      ]),
    );
  }

  Widget _examRow(BuildContext c, Exam e, Course? course) => AppCard(
        padding: const EdgeInsets.all(12),
        onTap: () => c.push('/exam-form', extra: e),
        child: Row(children: [
          const Icon(Icons.quiz_rounded, color: AppColors.pink),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${course?.name ?? ''} • ${e.title}', style: const TextStyle(fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(jDateTime(e.examAt), style: TextStyle(color: c.muted, fontSize: 12)),
          ])),
          Chip2(countdownText(e.examAt), color: AppColors.pink),
        ]),
      );
}
