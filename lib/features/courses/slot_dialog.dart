import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers.dart';
import '../../core/utils/conflict.dart';
import '../../core/utils/fa.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_widgets.dart';
import '../../data/models.dart';

/// افزودن/ویرایش زمان هفتگی کلاس با تشخیص تداخل.
Future<void> showSlotDialog(BuildContext context, WidgetRef ref, {required Course course, CourseSlot? slot}) async {
  int weekday = slot?.weekday ?? 0;
  int start = slot?.startMin ?? 8 * 60;
  int end = slot?.endMin ?? 10 * 60;
  final loc = TextEditingController(text: slot?.location ?? '');
  String? err;

  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, setS) => AlertDialog(
        title: Text(slot == null ? 'افزودن زمان کلاس' : 'ویرایش زمان کلاس'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownField<int>(label: 'روز هفته', value: weekday, items: {for (var i = 0; i < 7; i++) i: jWeekdays[i]}, onChanged: (v) => setS(() => weekday = v)),
            const SizedBox(height: 12),
            TimeField(label: 'ساعت شروع', minutes: start, onChanged: (v) => setS(() => start = v)),
            const SizedBox(height: 12),
            TimeField(label: 'ساعت پایان', minutes: end, onChanged: (v) => setS(() => end = v)),
            const SizedBox(height: 12),
            AppField(controller: loc, label: 'مکان (اختیاری)'),
            if (err != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(err!, style: const TextStyle(color: Colors.redAccent))),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('انصراف')),
          FilledButton(
            onPressed: () {
              if (end <= start) { setS(() => err = 'ساعت پایان باید بعد از ساعت شروع باشد'); return; }
              Navigator.pop(c, true);
            },
            child: const Text('ذخیره'),
          ),
        ],
      ),
    ),
  );
  if (ok != true || !context.mounted) return;

  final db = ref.read(dbProvider);
  // تشخیص تداخل با سایر کلاس‌های همان روز
  final courses = {for (final c in await db.courses()) c.id!: c};
  final clashes = (await db.slots()).where((s) => s.id != slot?.id && s.weekday == weekday && minutesOverlap(start, end, s.startMin, s.endMin)).toList();
  if (clashes.isNotEmpty && context.mounted) {
    final names = clashes.map((s) => '• ${courses[s.courseId]?.name ?? '؟'} (${minToHm(s.startMin)} تا ${minToHm(s.endMin)})').join('\n');
    final go = await confirmDialog(context, 'تداخل زمانی', 'این زمان با کلاس‌های زیر تداخل دارد:\n$names\n\nبا این حال ذخیره شود؟', confirm: 'ذخیره با تداخل');
    if (!go) return;
  }
  final m = CourseSlot(courseId: course.id!, weekday: weekday, startMin: start, endMin: end, location: loc.text.trim()).toMap();
  if (slot == null) { await db.insert('course_schedules', m); } else { await db.update('course_schedules', slot.id!, m); }
  await ref.read(changesProvider)();
  if (context.mounted) showMsg(context, 'زمان کلاس ذخیره شد');
}
