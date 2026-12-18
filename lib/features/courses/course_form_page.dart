import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/fa.dart';
import '../../core/utils/gpa.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_widgets.dart';
import '../../data/models.dart';

class CourseFormPage extends ConsumerStatefulWidget {
  const CourseFormPage({super.key, this.course});
  final Course? course;
  @override
  ConsumerState<CourseFormPage> createState() => _S();
}

class _S extends ConsumerState<CourseFormPage> {
  final _key = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.course?.name);
  late final teacher = TextEditingController(text: widget.course?.teacher);
  late final credits = TextEditingController(text: widget.course == null ? '۳' : fa(widget.course!.credits.toStringAsFixed(widget.course!.credits % 1 == 0 ? 0 : 1)));
  late final desc = TextEditingController(text: widget.course?.description);
  late int color = widget.course?.color ?? AppColors.purple.toARGB32Compat();
  int? semesterId;
  bool _semInit = false;

  Future<void> _save() async {
    if (!_key.currentState!.validate()) return;
    final c = Course(name: name.text.trim(), teacher: teacher.text.trim(), credits: parseNum(credits.text)!, color: color, description: desc.text.trim(), semesterId: semesterId);
    final db = ref.read(dbProvider);
    int id;
    if (widget.course == null) { id = await db.insert('courses', c.toMap()); } else { id = widget.course!.id!; await db.update('courses', id, c.toMap()); }
    await ref.read(changesProvider)();
    if (!mounted) return;
    if (widget.course == null) {
      context.pushReplacement('/course/$id');
      showMsg(context, 'درس ثبت شد. حالا می‌توانید زمان کلاس را اضافه کنید.');
    } else {
      context.pop();
      showMsg(context, 'تغییرات ذخیره شد');
    }
  }

  @override
  Widget build(BuildContext context) {
    final sems = ref.watch(semestersProvider).valueOrNull ?? const <Semester>[];
    if (!_semInit && ref.watch(semestersProvider).hasValue) {
      _semInit = true;
      semesterId = widget.course != null ? widget.course!.semesterId : sems.where((s) => s.isCurrent).map((s) => s.id).firstOrNull;
    }
    final semItems = <int?, String>{null: 'بدون ترم', for (final s in sems) s.id: s.title};
    return Scaffold(
      appBar: AppBar(title: Text(widget.course == null ? 'درس جدید' : 'ویرایش درس')),
      body: Form(
        key: _key,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          AppField(controller: name, label: 'نام درس', validator: (v) => requiredText(v, 'نام درس را وارد کنید')),
          const SizedBox(height: 14),
          AppField(controller: teacher, label: 'نام استاد (اختیاری)'),
          const SizedBox(height: 14),
          AppField(controller: credits, label: 'تعداد واحد', keyboard: const TextInputType.numberWithOptions(decimal: true), validator: (v) => validateCredits(parseNum(v))),
          const SizedBox(height: 14),
          if (sems.isNotEmpty) ...[
            DropdownField<int?>(label: 'ترم تحصیلی', value: semItems.containsKey(semesterId) ? semesterId : null, items: semItems, onChanged: (v) => setState(() => semesterId = v)),
            const SizedBox(height: 14),
          ],
          AppField(controller: desc, label: 'منابع و توضیحات', maxLines: 5),
          const SizedBox(height: 16),
          Text('رنگ درس', style: TextStyle(color: context.muted)),
          const SizedBox(height: 8),
          ColorPickerRow(selected: color, onChanged: (c) => setState(() => color = c)),
          const SizedBox(height: 24),
          FilledButton(onPressed: _save, child: const Text('ذخیره')),
        ]),
      ),
    );
  }
}
