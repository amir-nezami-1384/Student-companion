import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/fa.dart';
import '../../core/widgets/common.dart';
import '../../data/models.dart';
import 'slot_dialog.dart';

class CourseDetailPage extends ConsumerWidget {
  const CourseDetailPage({super.key, required this.courseId});
  final int courseId;

  Future<void> _delete(BuildContext context, WidgetRef ref, Course c) async {
    final db = ref.read(dbProvider);
    final n = await db.courseRelatedCounts(courseId);
    if (!context.mounted) return;
    final msg = 'با حذف «${c.name}»:\n'
        '• ${fa(n['slots'])} زمان کلاس، ${fa(n['tasks'])} تکلیف و ${fa(n['exams'])} امتحان همین درس حذف می‌شوند.\n'
        '• ${fa(n['notes'])} یادداشت و ${fa(n['sessions'])} جلسه مطالعه حفظ می‌شوند (فقط ارتباطشان با درس برداشته می‌شود).\n'
        '• ${fa(n['grades'])} نمره در تاریخچه معدل باقی می‌ماند.\n\nاین کار قابل بازگشت نیست.';
    if (!await confirmDialog(context, 'حذف درس', msg, confirm: 'حذف درس', danger: true)) return;
    await db.delete('courses', courseId);
    await ref.read(changesProvider)();
    if (context.mounted) { context.pop(); showMsg(context, 'درس حذف شد'); }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final courses = ref.watch(coursesProvider);
    final slots = ref.watch(slotsProvider).valueOrNull ?? const <CourseSlot>[];
    final tasks = ref.watch(tasksProvider).valueOrNull ?? const <Task>[];
    final exams = ref.watch(examsProvider).valueOrNull ?? const <Exam>[];
    final notes = ref.watch(notesProvider).valueOrNull ?? const <Note>[];
    final grades = ref.watch(gradesProvider).valueOrNull ?? const <GradeEntry>[];
    final sems = ref.watch(semestersProvider).valueOrNull ?? const <Semester>[];
    return courses.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('$e'))),
      data: (list) {
        final c = list.where((x) => x.id == courseId).firstOrNull;
        if (c == null) return Scaffold(appBar: AppBar(), body: const EmptyState(icon: Icons.search_off_rounded, title: 'این درس پیدا نشد'));
        final color = Color(c.color);
        final mySlots = slots.where((s) => s.courseId == courseId).toList();
        final myTasks = tasks.where((t) => t.courseId == courseId).toList();
        final myExams = exams.where((e) => e.courseId == courseId).toList();
        final myNotes = notes.where((n) => n.courseId == courseId).toList();
        final myGrades = grades.where((g) => g.courseId == courseId).toList();
        return Scaffold(
          appBar: AppBar(title: Text(c.name), actions: [
            IconButton(onPressed: () => context.push('/course-form', extra: c), icon: const Icon(Icons.edit_rounded)),
            IconButton(onPressed: () => _delete(context, ref, c), icon: const Icon(Icons.delete_outline_rounded)),
          ]),
          body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 32), children: [
            AppCard(
              color: tint(color, context.dark ? 0.25 : 0.18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(c.name, style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                if (c.teacher.isNotEmpty) Text('استاد: ${c.teacher}'),
                Text('${fa(c.credits.toStringAsFixed(c.credits % 1 == 0 ? 0 : 1))} واحد'),
                if (c.semesterId != null) Text('ترم: ${sems.where((s) => s.id == c.semesterId).map((s) => s.title).firstOrNull ?? ''}'),
              ]),
            ),
            SectionTitle('زمان کلاس‌ها', action: 'افزودن', onAction: () => showSlotDialog(context, ref, course: c)),
            if (mySlots.isEmpty) Text('زمانی ثبت نشده است.', style: TextStyle(color: context.muted)),
            for (final s in mySlots)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  onTap: () => showSlotDialog(context, ref, course: c, slot: s),
                  child: Row(children: [
                    Icon(Icons.schedule_rounded, color: color),
                    const SizedBox(width: 10),
                    Expanded(child: Text('${jWeekdays[s.weekday]}  ${minToHm(s.startMin)} تا ${minToHm(s.endMin)}${s.location.isEmpty ? '' : ' • ${s.location}'}')),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () async {
                        if (!await confirmDialog(context, 'حذف زمان کلاس', 'این زمان حذف شود؟', confirm: 'حذف', danger: true)) return;
                        await ref.read(dbProvider).delete('course_schedules', s.id!);
                        await ref.read(changesProvider)();
                      },
                    ),
                  ]),
                ),
              ),
            SectionTitle('نمرات ثبت‌شده', action: 'معدل', onAction: () => context.push('/gpa')),
            if (myGrades.isEmpty) Text('نمره‌ای ثبت نشده. از بخش معدل می‌توانید نمره این درس را ثبت کنید.', style: TextStyle(color: context.muted)),
            for (final g in myGrades)
              ListTile(
                dense: true,
                leading: Icon(g.provisional ? Icons.hourglass_empty_rounded : Icons.grade_rounded, color: color),
                title: Text('نمره: ${fa(g.score)}${g.provisional ? ' (موقت)' : ''}'),
                subtitle: Text(sems.where((s) => s.id == g.semesterId).map((s) => s.title).firstOrNull ?? ''),
              ),
            SectionTitle('تکالیف (${fa(myTasks.length)})', action: 'افزودن', onAction: () => context.push('/task-form?course=$courseId')),
            if (myTasks.isEmpty) Text('تکلیفی ندارد.', style: TextStyle(color: context.muted)),
            for (final t in myTasks)
              ListTile(
                dense: true,
                leading: Icon(t.done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, color: t.done ? AppColors.green : context.muted),
                title: Text(t.title, style: TextStyle(decoration: t.done ? TextDecoration.lineThrough : null)),
                subtitle: Text(jDateTime(t.dueAt)),
                onTap: () => context.push('/task-form', extra: t),
              ),
            SectionTitle('امتحانات (${fa(myExams.length)})', action: 'افزودن', onAction: () => context.push('/exam-form')),
            for (final e in myExams)
              ListTile(dense: true, leading: const Icon(Icons.quiz_rounded, color: AppColors.pink), title: Text(e.title), subtitle: Text('${jDateTime(e.examAt)} • ${countdownText(e.examAt)}'), onTap: () => context.push('/exam-form', extra: e)),
            if (myExams.isEmpty) Text('امتحانی ثبت نشده.', style: TextStyle(color: context.muted)),
            SectionTitle('یادداشت‌ها (${fa(myNotes.length)})', action: 'افزودن', onAction: () => context.push('/note-form?course=$courseId')),
            for (final n in myNotes) ListTile(dense: true, leading: const Icon(Icons.sticky_note_2_rounded, color: AppColors.yellow), title: Text(n.title), subtitle: Text(n.body, maxLines: 1, overflow: TextOverflow.ellipsis), onTap: () => context.push('/note-form', extra: n)),
            if (myNotes.isEmpty) Text('یادداشتی ندارد.', style: TextStyle(color: context.muted)),
            if (c.description.isNotEmpty) ...[
              const SectionTitle('منابع و توضیحات'),
              AppCard(child: SizedBox(width: double.infinity, child: Text(c.description))),
            ],
          ]),
        );
      },
    );
  }
}
