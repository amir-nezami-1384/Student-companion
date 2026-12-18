import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/fa.dart';
import '../../core/utils/gpa.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_widgets.dart';
import '../../data/models.dart';

List<GradeInput> _inputs(Iterable<GradeEntry> g) => g.map((e) => GradeInput(e.score, e.credits, provisional: e.provisional)).toList();

String suggestSemesterTitle() {
  final j = toJ(DateTime.now());
  return j.month >= 7 ? 'نیم‌سال اول ${fa(j.year)}-${fa(j.year + 1)}' : 'نیم‌سال دوم ${fa(j.year - 1)}-${fa(j.year)}';
}

class GpaPage extends ConsumerWidget {
  const GpaPage({super.key});

  Future<void> _semesterDialog(BuildContext context, WidgetRef ref, {Semester? sem}) async {
    final ctrl = TextEditingController(text: sem?.title ?? suggestSemesterTitle());
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(sem == null ? 'ترم جدید' : 'ویرایش نام ترم'),
        content: TextField(controller: ctrl, decoration: inputDeco(c, 'عنوان ترم')),
        actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('انصراف')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('ذخیره'))],
      ),
    );
    if (ok != true) return;
    if (ctrl.text.trim().isEmpty) { if (context.mounted) showMsg(context, 'عنوان ترم نمی‌تواند خالی باشد', error: true); return; }
    final db = ref.read(dbProvider);
    if (sem == null) {
      final first = (await db.semesters()).isEmpty;
      final id = await db.insert('semesters', {'title': ctrl.text.trim(), 'is_current': 0});
      if (first) await db.setCurrentSemester(id);
    } else {
      await db.update('semesters', sem.id!, {'title': ctrl.text.trim()});
    }
    await ref.read(changesProvider)();
  }

  Future<void> _gradeDialog(BuildContext context, WidgetRef ref, Semester sem, {GradeEntry? grade}) async {
    final courses = await ref.read(coursesProvider.future);
    final existing = await ref.read(gradesProvider.future);
    if (!context.mounted) return;
    int? courseId = grade?.courseId;
    final title = TextEditingController(text: grade?.title);
    final credits = TextEditingController(text: grade == null ? '' : fa(grade.credits));
    final score = TextEditingController(text: grade == null ? '' : fa(grade.score));
    bool prov = grade?.provisional ?? false;
    final key = GlobalKey<FormState>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setS) => AlertDialog(
          title: Text(grade == null ? 'ثبت نمره' : 'ویرایش نمره'),
          content: SingleChildScrollView(
            child: Form(
              key: key,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                DropdownField<int?>(
                  label: 'درس', value: courses.any((x) => x.id == courseId) ? courseId : null,
                  items: {null: 'درس دلخواه (بدون پیوند)', for (final x in courses) x.id: x.name},
                  onChanged: (v) => setS(() {
                    courseId = v;
                    final co = courses.where((x) => x.id == v).firstOrNull;
                    if (co != null) { title.text = co.name; credits.text = fa(co.credits.toStringAsFixed(co.credits % 1 == 0 ? 0 : 1)); }
                  }),
                ),
                const SizedBox(height: 12),
                AppField(controller: title, label: 'نام درس', validator: (v) => (v == null || v.trim().isEmpty) ? 'نام درس را وارد کنید' : null),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: AppField(controller: credits, label: 'واحد', keyboard: const TextInputType.numberWithOptions(decimal: true), validator: (v) => validateCredits(parseNum(v)))),
                  const SizedBox(width: 10),
                  Expanded(child: AppField(controller: score, label: 'نمره (۰ تا ۲۰)', keyboard: const TextInputType.numberWithOptions(decimal: true), validator: (v) => validateScore(parseNum(v)))),
                ]),
                SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('نمره موقت'), subtitle: const Text('در معدل قطعی حساب نمی‌شود'), value: prov, onChanged: (v) => setS(() => prov = v)),
              ]),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('انصراف')),
            FilledButton(onPressed: () {
              if (!key.currentState!.validate()) return;
              if (courseId != null && existing.any((g) => g.id != grade?.id && g.courseId == courseId && g.semesterId == sem.id)) {
                showMsg(c, 'برای این درس در این ترم قبلاً نمره ثبت شده است', error: true);
                return;
              }
              Navigator.pop(c, true);
            }, child: const Text('ذخیره')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final g = GradeEntry(semesterId: sem.id!, courseId: courseId, title: title.text.trim(), credits: parseNum(credits.text)!, score: parseNum(score.text)!, provisional: prov);
    final db = ref.read(dbProvider);
    if (grade == null) { await db.insert('grades', g.toMap()); } else { await db.update('grades', grade.id!, g.toMap()); }
    await ref.read(changesProvider)();
    if (context.mounted) showMsg(context, 'نمره ذخیره شد');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sems = ref.watch(semestersProvider);
    final grades = ref.watch(gradesProvider).valueOrNull ?? const <GradeEntry>[];
    return Scaffold(
      appBar: AppBar(title: const Text('معدل و نمرات')),
      floatingActionButton: FloatingActionButton.extended(onPressed: () => _semesterDialog(context, ref), icon: const Icon(Icons.add), label: const Text('ترم جدید')),
      body: asyncBody(sems, (list) {
        if (list.isEmpty) return EmptyState(icon: Icons.calculate_rounded, title: 'هنوز ترمی ثبت نشده', message: 'ابتدا یک ترم بسازید، سپس نمره دروس را در آن وارد کنید.', actionLabel: 'ساخت ترم', onAction: () => _semesterDialog(context, ref));
        final all = _inputs(grades);
        final cum = Gpa.weighted(all);
        final cumProv = Gpa.weighted(all, includeProvisional: true);
        final hasProv = grades.any((g) => g.provisional);
        final termVals = <double>[], termLabels = <String>[];
        for (final s in list.reversed) {
          final v = Gpa.weighted(_inputs(grades.where((g) => g.semesterId == s.id)));
          if (v != null) { termVals.add(v); termLabels.add(s.title.length > 9 ? '${s.title.substring(0, 9)}…' : s.title); }
        }
        return ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 90), children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(gradient: const LinearGradient(colors: [AppColors.purple, AppColors.blue], begin: Alignment.topRight, end: Alignment.bottomLeft), borderRadius: BorderRadius.circular(26)),
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('معدل کل', style: TextStyle(color: Colors.white70)),
                Text(cum == null ? '—' : fmtNum(cum), style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w900)),
                Text('${fa(Gpa.totalCredits(all).toStringAsFixed(Gpa.totalCredits(all) % 1 == 0 ? 0 : 1))} واحد گذرانده', style: const TextStyle(color: Colors.white70)),
              ])),
              if (hasProv && cumProv != null)
                Column(children: [
                  const Text('معدل احتمالی', style: TextStyle(color: Colors.white70, fontSize: 12)),
                  Text(fmtNum(cumProv), style: const TextStyle(color: AppColors.yellow, fontSize: 24, fontWeight: FontWeight.w800)),
                  const Text('با نمرات موقت', style: TextStyle(color: Colors.white70, fontSize: 11)),
                ]),
            ]),
          ),
          if (termVals.length >= 2) ...[
            const SectionTitle('مقایسه معدل ترم‌ها'),
            AppCard(child: SimpleBarChart(values: termVals, labels: termLabels, valueLabel: (v) => fmtNum(v), color: AppColors.purple, highlightLast: true)),
          ],
          const SectionTitle('ترم‌ها'),
          for (final s in list) _semesterCard(context, ref, s, grades.where((g) => g.semesterId == s.id).toList()),
        ]);
      }),
    );
  }

  Widget _semesterCard(BuildContext context, WidgetRef ref, Semester s, List<GradeEntry> g) {
    final fin = Gpa.weighted(_inputs(g));
    final prov = Gpa.weighted(_inputs(g), includeProvisional: true);
    final cr = Gpa.totalCredits(_inputs(g), includeProvisional: true);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        padding: EdgeInsets.zero,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            initiallyExpanded: s.isCurrent,
            tilePadding: const EdgeInsets.symmetric(horizontal: 16),
            title: Row(children: [Flexible(child: Text(s.title, style: const TextStyle(fontWeight: FontWeight.w800))), if (s.isCurrent) const Padding(padding: EdgeInsets.only(right: 8), child: Chip2('ترم جاری', color: AppColors.green))]),
            subtitle: Text('معدل ترم: ${fin == null ? (prov == null ? '—' : '${fmtNum(prov)} (موقت)') : fmtNum(fin)} • ${fa(cr.toStringAsFixed(cr % 1 == 0 ? 0 : 1))} واحد'),
            trailing: PopupMenuButton<String>(
              onSelected: (v) async {
                final db = ref.read(dbProvider);
                if (v == 'cur') { await db.setCurrentSemester(s.id!); await ref.read(changesProvider)(); }
                if (v == 'ren') await _semesterDialog(context, ref, sem: s);
                if (v == 'del') {
                  if (!await confirmDialog(context, 'حذف ترم', 'ترم «${s.title}» و ${fa(g.length)} نمره آن حذف می‌شود. (درس‌ها حذف نمی‌شوند)', confirm: 'حذف', danger: true)) return;
                  await db.delete('semesters', s.id!);
                  await ref.read(changesProvider)();
                }
              },
              itemBuilder: (_) => const [PopupMenuItem(value: 'cur', child: Text('تعیین به‌عنوان ترم جاری')), PopupMenuItem(value: 'ren', child: Text('ویرایش نام')), PopupMenuItem(value: 'del', child: Text('حذف ترم'))],
            ),
            children: [
              if (g.isEmpty) Padding(padding: const EdgeInsets.all(12), child: Text('نمره‌ای ثبت نشده.', style: TextStyle(color: context.muted))),
              for (final e in g)
                ListTile(
                  dense: true,
                  title: Text(e.title),
                  subtitle: Text('${fa(e.credits.toStringAsFixed(e.credits % 1 == 0 ? 0 : 1))} واحد${e.provisional ? ' • موقت' : ''}'),
                  leading: CircleAvatar(radius: 18, backgroundColor: tint(e.provisional ? AppColors.yellow : _scoreColor(e.score), 0.25), child: Text(fa(e.score % 1 == 0 ? e.score.toInt() : e.score), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800))),
                  onTap: () => _gradeDialog(context, ref, s, grade: e),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline_rounded),
                    onPressed: () async {
                      if (!await confirmDialog(context, 'حذف نمره', 'نمره «${e.title}» حذف شود؟', confirm: 'حذف', danger: true)) return;
                      await ref.read(dbProvider).delete('grades', e.id!);
                      await ref.read(changesProvider)();
                    },
                  ),
                ),
              Padding(padding: const EdgeInsets.all(8), child: TextButton.icon(onPressed: () => _gradeDialog(context, ref, s), icon: const Icon(Icons.add), label: const Text('ثبت نمره'))),
            ],
          ),
        ),
      ),
    );
  }

  Color _scoreColor(double s) => s >= 17 ? AppColors.green : s >= 12 ? AppColors.blue : s >= 10 ? AppColors.yellow : AppColors.pink;
}
