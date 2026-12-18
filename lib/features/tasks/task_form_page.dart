import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_widgets.dart';
import '../../data/models.dart';
import 'tasks_page.dart';

class TaskFormPage extends ConsumerStatefulWidget {
  const TaskFormPage({super.key, this.task, this.courseId, this.date});
  final Task? task;
  final int? courseId, date;
  @override
  ConsumerState<TaskFormPage> createState() => _S();
}

class _S extends ConsumerState<TaskFormPage> {
  final _key = GlobalKey<FormState>();
  late final title = TextEditingController(text: widget.task?.title);
  late final desc = TextEditingController(text: widget.task?.description);
  late int? courseId = widget.task?.courseId ?? widget.courseId;
  late DateTime day = DateTime(
    (widget.task?.dueAt ?? (widget.date != null ? DateTime.fromMillisecondsSinceEpoch(widget.date!) : DateTime.now().add(const Duration(days: 1)))).year,
    (widget.task?.dueAt ?? (widget.date != null ? DateTime.fromMillisecondsSinceEpoch(widget.date!) : DateTime.now().add(const Duration(days: 1)))).month,
    (widget.task?.dueAt ?? (widget.date != null ? DateTime.fromMillisecondsSinceEpoch(widget.date!) : DateTime.now().add(const Duration(days: 1)))).day,
  );
  late int minutes = widget.task == null ? 23 * 60 + 59 : widget.task!.dueAt.hour * 60 + widget.task!.dueAt.minute;
  late int priority = widget.task?.priority ?? 1;
  late int status = widget.task?.status ?? 0;
  late int? reminder = widget.task == null ? 60 : widget.task!.reminderMin;

  Future<void> _save() async {
    if (!_key.currentState!.validate()) return;
    final due = DateTime(day.year, day.month, day.day, 0, minutes);
    final t = Task(
      courseId: courseId, title: title.text.trim(), description: desc.text.trim(), dueAt: due, priority: priority, status: status,
      completedAt: status == 2 ? (widget.task?.completedAt ?? DateTime.now()) : null, reminderMin: reminder,
    );
    final db = ref.read(dbProvider);
    if (widget.task == null) { await db.insert('tasks', t.toMap()); } else { await db.update('tasks', widget.task!.id!, t.toMap()); }
    await ref.read(changesProvider)();
    if (mounted) { context.pop(); showMsg(context, 'تکلیف ذخیره شد'); }
  }

  Future<void> _delete() async {
    if (!await confirmDialog(context, 'حذف تکلیف', 'این تکلیف حذف شود؟', confirm: 'حذف', danger: true)) return;
    await ref.read(dbProvider).delete('tasks', widget.task!.id!);
    await ref.read(changesProvider)();
    if (mounted) { context.pop(); showMsg(context, 'حذف شد'); }
  }

  @override
  Widget build(BuildContext context) {
    final courses = ref.watch(coursesProvider).valueOrNull ?? const <Course>[];
    final items = <int?, String>{null: 'بدون درس', for (final c in courses) c.id: c.name};
    return Scaffold(
      appBar: AppBar(title: Text(widget.task == null ? 'تکلیف جدید' : 'ویرایش تکلیف'), actions: [if (widget.task != null) IconButton(onPressed: _delete, icon: const Icon(Icons.delete_outline_rounded))]),
      body: Form(
        key: _key,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          AppField(controller: title, label: 'عنوان', validator: (v) => requiredText(v, 'عنوان تکلیف را وارد کنید')),
          const SizedBox(height: 14),
          DropdownField<int?>(label: 'درس مرتبط', value: items.containsKey(courseId) ? courseId : null, items: items, onChanged: (v) => setState(() => courseId = v)),
          const SizedBox(height: 14),
          AppField(controller: desc, label: 'توضیحات', maxLines: 4),
          const SizedBox(height: 14),
          DateField(label: 'تاریخ تحویل', value: day, onChanged: (d) => setState(() => day = d)),
          const SizedBox(height: 14),
          TimeField(label: 'ساعت تحویل', minutes: minutes, onChanged: (v) => setState(() => minutes = v)),
          const SizedBox(height: 14),
          DropdownField<int>(label: 'اولویت', value: priority, items: {for (var i = 0; i < 3; i++) i: taskPriorities[i]}, onChanged: (v) => setState(() => priority = v)),
          const SizedBox(height: 14),
          DropdownField<int>(label: 'وضعیت', value: status, items: {for (var i = 0; i < 3; i++) i: taskStatuses[i]}, onChanged: (v) => setState(() => status = v)),
          const SizedBox(height: 14),
          DropdownField<int?>(label: 'یادآوری', value: reminder, items: reminderOptions, onChanged: (v) => setState(() => reminder = v)),
          const SizedBox(height: 24),
          FilledButton(onPressed: _save, child: const Text('ذخیره')),
        ]),
      ),
    );
  }
}
