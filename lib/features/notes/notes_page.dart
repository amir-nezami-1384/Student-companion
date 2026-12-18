import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/fa.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_widgets.dart';
import '../../data/models.dart';

class NotesPage extends ConsumerStatefulWidget {
  const NotesPage({super.key});
  @override
  ConsumerState<NotesPage> createState() => _S();
}

class _S extends ConsumerState<NotesPage> {
  String q = '';
  String? cat;
  @override
  Widget build(BuildContext context) {
    final notesA = ref.watch(notesProvider);
    final cm = {for (final c in ref.watch(coursesProvider).valueOrNull ?? const <Course>[]) c.id!: c};
    return Scaffold(
      appBar: AppBar(title: const Text('یادداشت‌ها')),
      floatingActionButton: FloatingActionButton.extended(onPressed: () => context.push('/note-form'), icon: const Icon(Icons.add), label: const Text('یادداشت جدید')),
      body: asyncBody(notesA, (all) {
        if (all.isEmpty) return EmptyState(icon: Icons.sticky_note_2_rounded, title: 'یادداشتی ندارید', message: 'نکته‌های درسی و ایده‌هایت را اینجا نگه دار.', actionLabel: 'یادداشت جدید', onAction: () => context.push('/note-form'));
        final cats = {for (final n in all) if (n.category.isNotEmpty) n.category}.toList();
        final ql = q.trim().toLowerCase();
        final list = all.where((n) => (cat == null || n.category == cat) && (ql.isEmpty || n.title.toLowerCase().contains(ql) || n.body.toLowerCase().contains(ql))).toList();
        return Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(onChanged: (v) => setState(() => q = v), decoration: inputDeco(context, 'جست‌وجو در یادداشت‌ها', prefix: const Icon(Icons.search_rounded))),
          ),
          if (cats.isNotEmpty)
            SizedBox(height: 44, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
              Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: ChoiceChip(label: const Text('همه'), selected: cat == null, onSelected: (_) => setState(() => cat = null))),
              for (final c in cats) Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: ChoiceChip(label: Text(c), selected: cat == c, onSelected: (_) => setState(() => cat = c))),
            ])),
          Expanded(
            child: list.isEmpty
                ? const EmptyState(icon: Icons.search_off_rounded, title: 'یادداشتی پیدا نشد')
                : ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 90), children: [
                    for (final n in list)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: AppCard(
                          onTap: () => context.push('/note-form', extra: n),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [
                              Expanded(child: Text(n.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(Icons.delete_outline_rounded),
                                onPressed: () async {
                                  if (!await confirmDialog(context, 'حذف یادداشت', 'یادداشت «${n.title}» حذف شود؟', confirm: 'حذف', danger: true)) return;
                                  await ref.read(dbProvider).delete('notes', n.id!);
                                  await ref.read(changesProvider)();
                                },
                              ),
                            ]),
                            Text(n.body, maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(color: context.muted)),
                            const SizedBox(height: 8),
                            Wrap(spacing: 6, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                              if (n.courseId != null && cm[n.courseId] != null) Chip2(cm[n.courseId]!.name, color: Color(cm[n.courseId]!.color)),
                              if (n.category.isNotEmpty) Chip2(n.category, color: AppColors.blue, icon: Icons.label_rounded),
                              Text(jDate(n.updatedAt), style: TextStyle(fontSize: 12, color: context.muted)),
                            ]),
                          ]),
                        ),
                      ),
                  ]),
          ),
        ]);
      }),
    );
  }
}
