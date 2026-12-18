import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers.dart';
import '../../core/utils/conflict.dart';
import '../../core/utils/fa.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_widgets.dart';
import '../../data/calendar.dart';
import '../../data/models.dart';

class ExamFormPage extends ConsumerStatefulWidget {
  const ExamFormPage({super.key, this.exam, this.date});
  final Exam? exam;
  final int? date;
  @override
  ConsumerState<ExamFormPage> createState() => _S();
}

class _S extends ConsumerState<ExamFormPage> {
  final _key = GlobalKey<FormState>();
  late final title = TextEditingController(text: widget.exam?.title ?? 'امتحان پایان‌ترم');
  late final place = TextEditingController(text: widget.exam?.location);
  late final desc = TextEditingController(text: widget.exam?.description);
  late final duration = TextEditingController(text: fa(widget.exam?.durationMin ?? 90));
  late int? courseId = widget.exam?.courseId;
  late DateTime day = dateOnly(widget.exam?.examAt ?? (widget.date != null ? DateTime.fromMillisecondsSinceEpoch(widget.date!) : DateTime.now().add(const Duration(days: 7))));
  late int minutes = widget.exam == null ? 9 * 60 : widget.exam!.examAt.hour * 60 + widget.exam!.examAt.minute;
  late int? reminder = widget.exam == null ? 1440 : widget.exam!.reminderMin;

  Future<void> _save() async {
    if (!_key.currentState!.validate()) return;
    final at = DateTime(day.year, day.month, day.day, 0, minutes);
    final dur = parseIntFa(duration.text)!;
    final cal = await ref.read(calendarDataProvider.future);
    final clashes = findConflicts(
      TimeBlock('', at, at.add(Duration(minutes: dur))),
      cal.itemsOn(day).where((i) => i.kind != CalKind.task && !(i.ref is Exam && (i.ref as Exam).id == widget.exam?.id)).map((i) => TimeBlock('${kindLabel(i.kind)}: ${i.title}', i.start, i.end)),
    );
    if (clashes.isNotEmpty && mounted) {
      final go = await confirmDialog(context, 'تداخل زمانی', 'این امتحان با موارد زیر تداخل دارد:\n${clashes.map((c) => '• ${c.label} (${hm(c.start)} تا ${hm(c.end)})').join('\n')}\n\nبا این حال ذخیره شود؟', confirm: 'ذخیره با تداخل');
      if (!go) return;
    }
    final e = Exam(courseId: courseId!, title: title.text.trim(), examAt: at, durationMin: dur, location: place.text.trim(), description: desc.text.trim(), reminderMin: reminder);
    final db = ref.read(dbProvider);
    if (widget.exam == null) { await db.insert('exams', e.toMap()); } else { await db.update('exams', widget.exam!.id!, e.toMap()); }
    await ref.read(changesProvider)();
    if (mounted) { context.pop(); showMsg(context, 'امتحان ذخیره شد'); }
  }

  @override
  Widget build(BuildContext context) {
    final courses = ref.watch(coursesProvider).valueOrNull ?? const <Course>[];
    if (courses.isEmpty && ref.watch(coursesProvider).hasValue) {
      return Scaffold(appBar: AppBar(title: const Text('امتحان جدید')), body: EmptyState(icon: Icons.menu_book_rounded, title: 'ابتدا یک درس ثبت کنید', message: 'هر امتحان به یک درس وابسته است.', actionLabel: 'ثبت درس', onAction: () => context.pushReplacement('/course-form')));
    }
    return Scaffold(
      appBar: AppBar(title: Text(widget.exam == null ? 'امتحان جدید' : 'ویرایش امتحان')),
      body: Form(
        key: _key,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          DropdownField<int?>(label: 'درس', value: courses.any((c) => c.id == courseId) ? courseId : null, items: {for (final c in courses) c.id: c.name}, validator: (v) => v == null ? 'درس را انتخاب کنید' : null, onChanged: (v) => setState(() => courseId = v)),
          const SizedBox(height: 14),
          AppField(controller: title, label: 'عنوان امتحان', validator: (v) => requiredText(v, 'عنوان را وارد کنید')),
          const SizedBox(height: 14),
          DateField(label: 'تاریخ امتحان', value: day, onChanged: (d) => setState(() => day = d)),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: TimeField(label: 'ساعت شروع', minutes: minutes, onChanged: (v) => setState(() => minutes = v))),
            const SizedBox(width: 12),
            Expanded(child: AppField(controller: duration, label: 'مدت (دقیقه)', keyboard: TextInputType.number, validator: (v) { final n = parseIntFa(v); return (n == null || n <= 0 || n > 600) ? 'مدت نامعتبر' : null; })),
          ]),
          const SizedBox(height: 14),
          AppField(controller: place, label: 'محل برگزاری'),
          const SizedBox(height: 14),
          DropdownField<int?>(label: 'یادآوری', value: reminder, items: reminderOptions, onChanged: (v) => setState(() => reminder = v)),
          const SizedBox(height: 14),
          AppField(controller: desc, label: 'توضیحات', maxLines: 4),
          const SizedBox(height: 24),
          FilledButton(onPressed: _save, child: const Text('ذخیره')),
        ]),
      ),
    );
  }
}
