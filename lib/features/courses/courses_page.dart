import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/fa.dart';
import '../../core/widgets/common.dart';

class CoursesPage extends ConsumerWidget {
  const CoursesPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cal = ref.watch(calendarDataProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('دروس')),
      floatingActionButton: FloatingActionButton.extended(onPressed: () => context.push('/course-form'), icon: const Icon(Icons.add), label: const Text('درس جدید')),
      body: asyncBody(cal, (d) {
        if (d.courses.isEmpty) {
          return EmptyState(icon: Icons.menu_book_rounded, title: 'هنوز درسی ثبت نکرده‌اید', message: 'درس‌ها را اضافه کنید تا برنامه، تکالیف و نمرات به آن‌ها وصل شوند.', actionLabel: 'ثبت اولین درس', onAction: () => context.push('/course-form'));
        }
        final totalCredits = d.courses.fold<double>(0, (a, c) => a + c.credits);
        return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 90), children: [
          Padding(padding: const EdgeInsets.only(bottom: 10, right: 4), child: Text('${fa(d.courses.length)} درس • ${fa(totalCredits.toStringAsFixed(totalCredits % 1 == 0 ? 0 : 1))} واحد', style: TextStyle(color: context.muted))),
          for (final c in d.courses)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                onTap: () => context.push('/course/${c.id}'),
                child: Row(children: [
                  Container(width: 8, height: 64, decoration: BoxDecoration(color: Color(c.color), borderRadius: BorderRadius.circular(6))),
                  const SizedBox(width: 14),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(c.name, style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                    if (c.teacher.isNotEmpty) Text(c.teacher, style: TextStyle(color: context.muted)),
                    const SizedBox(height: 6),
                    Wrap(spacing: 6, runSpacing: 4, children: [
                      Chip2('${fa(c.credits.toStringAsFixed(c.credits % 1 == 0 ? 0 : 1))} واحد', color: Color(c.color)),
                      for (final s in d.slots.where((s) => s.courseId == c.id)) Chip2('${jWeekdays[s.weekday]} ${minToHm(s.startMin)}', color: Color(c.color), icon: Icons.schedule_rounded),
                      if (!d.slots.any((s) => s.courseId == c.id)) Text('زمان کلاس ثبت نشده', style: TextStyle(fontSize: 12, color: context.muted)),
                    ]),
                  ])),
                  Icon(Icons.chevron_left_rounded, color: context.muted),
                ]),
              ),
            ),
        ]);
      }),
    );
  }
}
