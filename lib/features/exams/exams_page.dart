import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/fa.dart';
import '../../core/widgets/common.dart';
import '../../data/models.dart';

class ExamsPage extends ConsumerWidget {
  const ExamsPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exams = ref.watch(examsProvider);
    final cm = {for (final c in ref.watch(coursesProvider).valueOrNull ?? const <Course>[]) c.id!: c};
    return Scaffold(
      appBar: AppBar(title: const Text('امتحانات')),
      floatingActionButton: FloatingActionButton.extended(onPressed: () => context.push('/exam-form'), icon: const Icon(Icons.add), label: const Text('امتحان جدید')),
      body: asyncBody(exams, (all) {
        if (all.isEmpty) return EmptyState(icon: Icons.quiz_rounded, title: 'امتحانی ثبت نشده', message: 'تاریخ امتحان‌ها را ثبت کن تا شمارش معکوس و یادآوری داشته باشی.', actionLabel: 'ثبت امتحان', onAction: () => context.push('/exam-form'));
        final now = DateTime.now();
        final up = all.where((e) => e.endAt.isAfter(now)).toList()..sort((a, b) => a.examAt.compareTo(b.examAt));
        final past = all.where((e) => !e.endAt.isAfter(now)).toList()..sort((a, b) => b.examAt.compareTo(a.examAt));
        return ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 90), children: [
          const SectionTitle('پیش‌رو'),
          if (up.isEmpty) Text('امتحان آینده‌ای ندارید.', style: TextStyle(color: context.muted)),
          for (final e in up) Padding(padding: const EdgeInsets.only(bottom: 10), child: _card(context, ref, e, cm[e.courseId], false)),
          if (past.isNotEmpty) ...[
            const SectionTitle('گذشته'),
            for (final e in past) Padding(padding: const EdgeInsets.only(bottom: 10), child: _card(context, ref, e, cm[e.courseId], true)),
          ],
        ]);
      }),
    );
  }

  Widget _card(BuildContext context, WidgetRef ref, Exam e, Course? c, bool past) {
    final color = c == null ? AppColors.pink : Color(c.color);
    final days = DateTime(e.examAt.year, e.examAt.month, e.examAt.day).difference(dateOnly(DateTime.now())).inDays;
    return Opacity(
      opacity: past ? 0.6 : 1,
      child: AppCard(
        onTap: () => context.push('/exam-form', extra: e),
        child: Row(children: [
          Container(
            width: 64, height: 64,
            decoration: BoxDecoration(color: tint(color, 0.2), borderRadius: BorderRadius.circular(18)),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(past ? '✓' : fa(days < 0 ? 0 : days), style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: color)),
              if (!past) Text(days == 0 ? 'امروز' : 'روز', style: TextStyle(fontSize: 11, color: color)),
            ]),
          ),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${c?.name ?? ''} • ${e.title}', style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(jDateTime(e.examAt), style: TextStyle(color: context.muted, fontSize: 12)),
            if (e.location.isNotEmpty) Text('محل: ${e.location}', style: TextStyle(color: context.muted, fontSize: 12)),
            if (!past) Text(countdownText(e.examAt), style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12)),
          ])),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () async {
              if (!await confirmDialog(context, 'حذف امتحان', 'این امتحان حذف شود؟', confirm: 'حذف', danger: true)) return;
              await ref.read(dbProvider).delete('exams', e.id!);
              await ref.read(changesProvider)();
              if (context.mounted) showMsg(context, 'حذف شد');
            },
          ),
        ]),
      ),
    );
  }
}
