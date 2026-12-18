import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/fa.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_widgets.dart';
import '../../data/models.dart';

const taskStatuses = ['انجام‌نشده', 'در حال انجام', 'انجام‌شده'];
const taskPriorities = ['کم', 'متوسط', 'زیاد'];
const priorityColors = [AppColors.green, AppColors.yellow, AppColors.pink];

class TasksPage extends ConsumerStatefulWidget {
  const TasksPage({super.key});
  @override
  ConsumerState<TasksPage> createState() => _S();
}

class _S extends ConsumerState<TasksPage> {
  int? courseFilter;
  String filter = 'all'; // all, todo, doing, done, overdue, soon
  bool asc = true;

  @override
  Widget build(BuildContext context) {
    final tasksA = ref.watch(tasksProvider);
    final courses = ref.watch(coursesProvider).valueOrNull ?? const <Course>[];
    final cm = {for (final c in courses) c.id!: c};
    return Scaffold(
      appBar: AppBar(title: const Text('تکالیف و پروژه‌ها'), actions: [
        IconButton(tooltip: asc ? 'نزدیک‌ترین موعد اول' : 'دورترین موعد اول', onPressed: () => setState(() => asc = !asc), icon: Icon(asc ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded)),
      ]),
      floatingActionButton: FloatingActionButton.extended(onPressed: () => context.push('/task-form'), icon: const Icon(Icons.add), label: const Text('تکلیف جدید')),
      body: asyncBody(tasksA, (all) {
        if (all.isEmpty) return EmptyState(icon: Icons.assignment_rounded, title: 'تکلیفی ثبت نشده', message: 'تکالیف و پروژه‌هایت را با موعد تحویل ثبت کن تا یادآوری دریافت کنی.', actionLabel: 'ثبت تکلیف', onAction: () => context.push('/task-form'));
        final now = DateTime.now();
        var list = all.where((t) => courseFilter == null || t.courseId == courseFilter).where((t) => switch (filter) {
              'todo' => t.status == 0,
              'doing' => t.status == 1,
              'done' => t.done,
              'overdue' => t.overdue,
              'soon' => !t.done && !t.overdue && t.dueAt.difference(now).inHours < 72,
              _ => true,
            }).toList();
        list.sort((a, b) => asc ? a.dueAt.compareTo(b.dueAt) : b.dueAt.compareTo(a.dueAt));
        final overdue = all.where((t) => t.overdue).length;
        final soon = all.where((t) => !t.done && !t.overdue && t.dueAt.difference(now).inHours < 72).length;
        return Column(children: [
          if (overdue + soon > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
              child: Row(children: [
                if (overdue > 0) Chip2('${fa(overdue)} عقب‌افتاده', color: Colors.redAccent, icon: Icons.warning_amber_rounded),
                const SizedBox(width: 8),
                if (soon > 0) Chip2('${fa(soon)} نزدیک موعد', color: AppColors.yellow, icon: Icons.alarm_rounded),
              ]),
            ),
          SizedBox(
            height: 44,
            child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
              for (final f in const [('all', 'همه'), ('todo', 'انجام‌نشده'), ('doing', 'در حال انجام'), ('done', 'انجام‌شده'), ('overdue', 'عقب‌افتاده'), ('soon', 'نزدیک موعد')])
                Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: ChoiceChip(label: Text(f.$2), selected: filter == f.$1, onSelected: (_) => setState(() => filter = f.$1))),
            ]),
          ),
          if (courses.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: DropdownField<int?>(label: 'فیلتر درس', value: courseFilter, items: {null: 'همه دروس', for (final c in courses) c.id: c.name}, onChanged: (v) => setState(() => courseFilter = v)),
            ),
          Expanded(
            child: list.isEmpty
                ? const EmptyState(icon: Icons.filter_alt_off_rounded, title: 'موردی با این فیلتر پیدا نشد')
                : ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 90), children: [for (final t in list) Padding(padding: const EdgeInsets.only(bottom: 8), child: _tile(t, cm[t.courseId]))]),
          ),
        ]);
      }),
    );
  }

  Widget _tile(Task t, Course? c) {
    final dueColor = t.done ? AppColors.green : t.overdue ? Colors.redAccent : (t.dueAt.difference(DateTime.now()).inHours < 72 ? AppColors.yellow : context.muted);
    return AppCard(
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
      onTap: () => context.push('/task-form', extra: t),
      child: Row(children: [
        IconButton(
          onPressed: () => _setStatus(t, t.done ? 0 : 2),
          icon: Icon(t.done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, color: t.done ? AppColors.green : context.muted, size: 28),
        ),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t.title, style: TextStyle(fontWeight: FontWeight.w700, decoration: t.done ? TextDecoration.lineThrough : null)),
          const SizedBox(height: 4),
          Wrap(spacing: 6, runSpacing: 4, children: [
            if (c != null) Chip2(c.name, color: Color(c.color)),
            Chip2('اولویت ${taskPriorities[t.priority]}', color: priorityColors[t.priority]),
            Chip2(taskStatuses[t.status], color: t.status == 1 ? AppColors.blue : context.muted),
          ]),
          const SizedBox(height: 4),
          Row(children: [
            Icon(Icons.schedule_rounded, size: 14, color: dueColor),
            const SizedBox(width: 4),
            Text('${jDateTime(t.dueAt)}${t.done ? '' : ' • ${t.overdue ? 'عقب‌افتاده' : countdownText(t.dueAt)}'}', style: TextStyle(fontSize: 12, color: dueColor)),
          ]),
        ])),
        PopupMenuButton<String>(
          onSelected: (v) async {
            if (v == 'edit') context.push('/task-form', extra: t);
            if (v == 'doing') _setStatus(t, 1);
            if (v == 'todo') _setStatus(t, 0);
            if (v == 'done') _setStatus(t, 2);
            if (v == 'del') {
              if (!await confirmDialog(context, 'حذف تکلیف', 'تکلیف «${t.title}» حذف شود؟', confirm: 'حذف', danger: true)) return;
              await ref.read(dbProvider).delete('tasks', t.id!);
              await ref.read(changesProvider)();
              if (mounted) showMsg(context, 'حذف شد');
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'edit', child: Text('ویرایش')),
            PopupMenuItem(value: 'todo', child: Text('انجام‌نشده')),
            PopupMenuItem(value: 'doing', child: Text('در حال انجام')),
            PopupMenuItem(value: 'done', child: Text('انجام‌شده')),
            PopupMenuItem(value: 'del', child: Text('حذف')),
          ],
        ),
      ]),
    );
  }

  Future<void> _setStatus(Task t, int s) async {
    await ref.read(dbProvider).update('tasks', t.id!, {'status': s, 'completed_at': s == 2 ? DateTime.now().millisecondsSinceEpoch : null});
    await ref.read(changesProvider)();
  }
}
