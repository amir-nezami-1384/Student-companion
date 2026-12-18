import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers.dart';
import '../../core/utils/fa.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_widgets.dart';
import '../../data/models.dart';

class NoteFormPage extends ConsumerStatefulWidget {
  const NoteFormPage({super.key, this.note, this.courseId});
  final Note? note;
  final int? courseId;
  @override
  ConsumerState<NoteFormPage> createState() => _S();
}

class _S extends ConsumerState<NoteFormPage> {
  final _key = GlobalKey<FormState>();
  late final title = TextEditingController(text: widget.note?.title);
  late final body = TextEditingController(text: widget.note?.body);
  late final category = TextEditingController(text: widget.note?.category);
  late int? courseId = widget.note?.courseId ?? widget.courseId;
  static const defaults = ['درسی', 'شخصی', 'ایده', 'مهم'];

  Future<void> _save() async {
    if (!_key.currentState!.validate()) return;
    final now = DateTime.now();
    final n = Note(title: title.text.trim(), body: body.text.trim(), courseId: courseId, category: category.text.trim(), createdAt: widget.note?.createdAt ?? now, updatedAt: now);
    final db = ref.read(dbProvider);
    if (widget.note == null) { await db.insert('notes', n.toMap()); } else { await db.update('notes', widget.note!.id!, n.toMap()); }
    await ref.read(changesProvider)();
    if (mounted) { context.pop(); showMsg(context, 'یادداشت ذخیره شد'); }
  }

  Future<void> _delete() async {
    if (!await confirmDialog(context, 'حذف یادداشت', 'این یادداشت حذف شود؟', confirm: 'حذف', danger: true)) return;
    await ref.read(dbProvider).delete('notes', widget.note!.id!);
    await ref.read(changesProvider)();
    if (mounted) { context.pop(); showMsg(context, 'حذف شد'); }
  }

  @override
  Widget build(BuildContext context) {
    final courses = ref.watch(coursesProvider).valueOrNull ?? const <Course>[];
    final existing = (ref.watch(notesProvider).valueOrNull ?? const <Note>[]).map((n) => n.category).where((c) => c.isNotEmpty);
    final suggestions = {...defaults, ...existing}.toList();
    return Scaffold(
      appBar: AppBar(title: Text(widget.note == null ? 'یادداشت جدید' : 'ویرایش یادداشت'), actions: [if (widget.note != null) IconButton(onPressed: _delete, icon: const Icon(Icons.delete_outline_rounded))]),
      body: Form(
        key: _key,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          AppField(controller: title, label: 'عنوان', validator: (v) => requiredText(v, 'عنوان را وارد کنید')),
          const SizedBox(height: 14),
          AppField(controller: body, label: 'متن یادداشت', maxLines: 10, validator: (v) => requiredText(v, 'متن یادداشت را وارد کنید')),
          const SizedBox(height: 14),
          DropdownField<int?>(label: 'درس مرتبط', value: courses.any((c) => c.id == courseId) ? courseId : null, items: {null: 'بدون درس', for (final c in courses) c.id: c.name}, onChanged: (v) => setState(() => courseId = v)),
          const SizedBox(height: 14),
          AppField(controller: category, label: 'دسته‌بندی'),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [for (final s in suggestions) ActionChip(label: Text(s), onPressed: () => setState(() => category.text = s))]),
          if (widget.note != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text('ثبت: ${jDateTime(widget.note!.createdAt)}  •  ویرایش: ${jDateTime(widget.note!.updatedAt)}', style: const TextStyle(fontSize: 12))),
          const SizedBox(height: 24),
          FilledButton(onPressed: _save, child: const Text('ذخیره')),
        ]),
      ),
    );
  }
}
