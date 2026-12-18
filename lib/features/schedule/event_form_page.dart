import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/conflict.dart';
import '../../core/utils/fa.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_widgets.dart';
import '../../data/calendar.dart';
import '../../data/models.dart';

class EventFormPage extends ConsumerStatefulWidget {
  const EventFormPage({super.key, this.event, this.date});
  final AppEvent? event;
  final int? date;
  @override
  ConsumerState<EventFormPage> createState() => _S();
}

class _S extends ConsumerState<EventFormPage> {
  final _key = GlobalKey<FormState>();
  late final title = TextEditingController(text: widget.event?.title);
  late final desc = TextEditingController(text: widget.event?.description);
  late DateTime day = dateOnly(widget.event?.startAt ?? (widget.date == null ? DateTime.now() : DateTime.fromMillisecondsSinceEpoch(widget.date!)));
  late int start = widget.event == null ? 17 * 60 : widget.event!.startAt.hour * 60 + widget.event!.startAt.minute;
  late int end = widget.event == null ? 18 * 60 : widget.event!.endAt.hour * 60 + widget.event!.endAt.minute;
  late int color = widget.event?.color ?? AppColors.green.toARGB32Compat();
  late int? reminder = widget.event == null ? 30 : widget.event!.reminderMin;
  String? err;

  Future<void> _save() async {
    if (!_key.currentState!.validate()) return;
    if (end <= start) { setState(() => err = 'ساعت پایان باید بعد از ساعت شروع باشد'); return; }
    setState(() => err = null);
    final s = DateTime(day.year, day.month, day.day, 0, start), e = DateTime(day.year, day.month, day.day, 0, end);
    final cal = await ref.read(calendarDataProvider.future);
    final clashes = findConflicts(
      TimeBlock('', s, e),
      cal.itemsOn(day).where((i) => i.kind != CalKind.task && i.ref != widget.event).where((i) => !(i.ref is AppEvent && (i.ref as AppEvent).id == widget.event?.id)).map((i) => TimeBlock('${kindLabel(i.kind)}: ${i.title}', i.start, i.end)),
    );
    if (clashes.isNotEmpty && mounted) {
      final go = await confirmDialog(context, 'تداخل زمانی', 'این رویداد با موارد زیر تداخل دارد:\n${clashes.map((c) => '• ${c.label} (${hm(c.start)} تا ${hm(c.end)})').join('\n')}\n\nبا این حال ذخیره شود؟', confirm: 'ذخیره با تداخل');
      if (!go) return;
    }
    final ev = AppEvent(title: title.text.trim(), description: desc.text.trim(), startAt: s, endAt: e, color: color, reminderMin: reminder);
    final db = ref.read(dbProvider);
    if (widget.event == null) { await db.insert('events', ev.toMap()); } else { await db.update('events', widget.event!.id!, ev.toMap()); }
    await ref.read(changesProvider)();
    if (mounted) { context.pop(); showMsg(context, 'رویداد ذخیره شد'); }
  }

  Future<void> _delete() async {
    if (!await confirmDialog(context, 'حذف رویداد', 'این رویداد حذف شود؟', confirm: 'حذف', danger: true)) return;
    await ref.read(dbProvider).delete('events', widget.event!.id!);
    await ref.read(changesProvider)();
    if (mounted) { context.pop(); showMsg(context, 'حذف شد'); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.event == null ? 'رویداد جدید' : 'ویرایش رویداد'), actions: [if (widget.event != null) IconButton(onPressed: _delete, icon: const Icon(Icons.delete_outline_rounded))]),
        body: Form(
          key: _key,
          child: ListView(padding: const EdgeInsets.all(16), children: [
            AppField(controller: title, label: 'عنوان رویداد', validator: (v) => requiredText(v, 'عنوان را وارد کنید')),
            const SizedBox(height: 14),
            DateField(label: 'تاریخ', value: day, onChanged: (d) => setState(() => day = d)),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(child: TimeField(label: 'شروع', minutes: start, onChanged: (v) => setState(() => start = v))),
              const SizedBox(width: 12),
              Expanded(child: TimeField(label: 'پایان', minutes: end, onChanged: (v) => setState(() => end = v))),
            ]),
            if (err != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(err!, style: const TextStyle(color: Colors.redAccent))),
            const SizedBox(height: 14),
            DropdownField<int?>(label: 'یادآوری', value: reminder, items: reminderOptions, onChanged: (v) => setState(() => reminder = v)),
            const SizedBox(height: 14),
            AppField(controller: desc, label: 'توضیحات', maxLines: 4),
            const SizedBox(height: 14),
            Text('رنگ', style: TextStyle(color: context.muted)),
            const SizedBox(height: 8),
            ColorPickerRow(selected: color, onChanged: (c) => setState(() => color = c)),
            const SizedBox(height: 24),
            FilledButton(onPressed: _save, child: const Text('ذخیره')),
          ]),
        ),
      );
}
