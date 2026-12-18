import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers.dart';
import '../../core/utils/fa.dart';
import '../../core/widgets/common.dart';
import '../../data/calendar.dart';
import '../../data/models.dart';
import '../courses/slot_dialog.dart';

/// جزئیات یک آیتم تقویم همراه با ویرایش و حذف.
Future<void> showCalItemSheet(BuildContext context, WidgetRef ref, CalItem it) {
  return showModalBottomSheet(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(width: 6, height: 40, decoration: BoxDecoration(color: it.color, borderRadius: BorderRadius.circular(4))),
            const SizedBox(width: 12),
            Expanded(child: Text(it.title, style: Theme.of(c).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800))),
            Chip2(kindLabel(it.kind), color: it.color),
          ]),
          const SizedBox(height: 12),
          _line(Icons.calendar_today_rounded, jDateLong(it.start)),
          if (it.kind != CalKind.task) _line(Icons.schedule_rounded, '${hm(it.start)} تا ${hm(it.end)}') else _line(Icons.schedule_rounded, 'موعد تحویل ${hm(it.start)}'),
          if (it.course != null && it.kind != CalKind.cls) _line(Icons.menu_book_rounded, it.course!.name),
          if (it.subtitle.isNotEmpty) _line(Icons.notes_rounded, it.subtitle),
          ..._extra(it),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: OutlinedButton.icon(onPressed: () { Navigator.pop(c); _edit(context, ref, it); }, icon: const Icon(Icons.edit_rounded), label: const Text('ویرایش'))),
            const SizedBox(width: 12),
            Expanded(child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: Colors.redAccent),
              onPressed: () async { Navigator.pop(c); await _delete(context, ref, it); },
              icon: const Icon(Icons.delete_outline_rounded), label: const Text('حذف'))),
          ]),
        ]),
      ),
    ),
  );
}

List<Widget> _extra(CalItem it) {
  final r = it.ref;
  if (r is Exam && r.description.isNotEmpty) return [_line(Icons.info_outline_rounded, r.description)];
  if (r is Task && r.description.isNotEmpty) return [_line(Icons.info_outline_rounded, r.description)];
  if (r is Exam) return [_line(Icons.hourglass_bottom_rounded, countdownText(r.examAt))];
  return [];
}

Widget _line(IconData i, String t) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(i, size: 18), const SizedBox(width: 10), Expanded(child: Text(t))]),
    );

void _edit(BuildContext context, WidgetRef ref, CalItem it) {
  final r = it.ref;
  if (r is CourseSlot) {
    showSlotDialog(context, ref, course: it.course!, slot: r);
  } else if (r is Exam) {
    context.push('/exam-form', extra: r);
  } else if (r is Task) {
    context.push('/task-form', extra: r);
  } else if (r is AppEvent) {
    context.push('/event-form', extra: r);
  }
}

Future<void> _delete(BuildContext context, WidgetRef ref, CalItem it) async {
  final r = it.ref;
  final msg = r is CourseSlot ? 'این زمان کلاس از برنامه هفتگی حذف شود؟ (کلاس در همه هفته‌ها حذف می‌شود)' : 'این مورد حذف شود؟ این کار قابل بازگشت نیست.';
  if (!await confirmDialog(context, 'حذف', msg, confirm: 'حذف', danger: true)) return;
  final db = ref.read(dbProvider);
  if (r is CourseSlot) await db.delete('course_schedules', r.id!);
  if (r is Exam) await db.delete('exams', r.id!);
  if (r is Task) await db.delete('tasks', r.id!);
  if (r is AppEvent) await db.delete('events', r.id!);
  await ref.read(changesProvider)();
  if (context.mounted) showMsg(context, 'حذف شد');
}
