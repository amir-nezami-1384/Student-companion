import 'dart:math';
import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/fa.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_widgets.dart';
import '../../data/models.dart';
import 'timer_controller.dart';

class StudyPage extends ConsumerStatefulWidget {
  const StudyPage({super.key});
  @override
  ConsumerState<StudyPage> createState() => _S();
}

class _S extends ConsumerState<StudyPage> {
  String mode = 'pomo';
  int? courseId;
  bool _init = false;

  String _mmss(int ms) {
    final s = max(0, ms) ~/ 1000;
    final h = s ~/ 3600;
    final m = (s % 3600) ~/ 60;
    return fa(h > 0 ? '${two(h)}:${two(m)}:${two(s % 60)}' : '${two(m)}:${two(s % 60)}');
  }

  Future<void> _finish() async {
    final saved = await ref.read(timerProvider.notifier).finish();
    if (!mounted) return;
    showMsg(context, saved == null ? 'جلسه کمتر از یک دقیقه بود و ذخیره نشد' : 'جلسه ذخیره شد: ${durationText(saved)}');
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(timerProvider);
    final s = ref.watch(settingsProvider);
    final courses = ref.watch(coursesProvider).valueOrNull ?? const <Course>[];
    final sessions = ref.watch(sessionsProvider).valueOrNull ?? const <StudySession>[];
    if (!_init) { _init = true; if (t.active) { mode = t.mode; courseId = t.courseId; } else { courseId = t.courseId; } }
    final cm = {for (final c in courses) c.id!: c};
    final today = sessions.where((e) => sameDayD(e.startedAt, DateTime.now())).toList();
    final todaySec = today.fold<int>(0, (a, e) => a + e.durationSec);

    return Scaffold(
      appBar: AppBar(title: const Text('مطالعه'), actions: [IconButton(tooltip: 'تنظیم زمان‌ها', onPressed: () => _settings(context), icon: const Icon(Icons.tune_rounded))]),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 32), children: [
        if (!t.active) ...[
          SegmentedButton<String>(
            segments: const [ButtonSegment(value: 'pomo', label: Text('پومودورو'), icon: Icon(Icons.timelapse_rounded)), ButtonSegment(value: 'free', label: Text('مطالعه آزاد'), icon: Icon(Icons.timer_outlined))],
            selected: {mode},
            onSelectionChanged: (v) => setState(() => mode = v.first),
          ),
          const SizedBox(height: 14),
          DropdownField<int?>(label: 'درس (اختیاری)', value: cm.containsKey(courseId) ? courseId : null, items: {null: 'بدون درس', for (final c in courses) c.id: c.name}, onChanged: (v) => setState(() => courseId = v)),
        ] else
          AppCard(child: Row(children: [
            Icon(t.mode == 'pomo' ? Icons.timelapse_rounded : Icons.timer_outlined, color: context.cs.primary),
            const SizedBox(width: 10),
            Expanded(child: Text('${t.mode == 'pomo' ? 'پومودورو' : 'مطالعه آزاد'}${t.courseId != null && cm[t.courseId] != null ? ' • ${cm[t.courseId]!.name}' : ''}', style: const TextStyle(fontWeight: FontWeight.w700))),
          ])),
        const SizedBox(height: 18),
        // نمایش زندهٔ تایمر بر اساس ساعت واقعی
        StreamBuilder<int>(
          stream: Stream.periodic(const Duration(milliseconds: 500), (i) => i),
          builder: (c, _) {
            final now = DateTime.now().millisecondsSinceEpoch;
            final pomo = (t.active ? t.mode : mode) == 'pomo';
            final target = t.active ? t.phaseTargetMs : (pomo ? s.focusMin * 60000 : 0);
            final elapsed = t.active ? t.elapsedMs(now) : 0;
            final shown = pomo ? target - elapsed : elapsed;
            final progress = pomo && target > 0 ? (elapsed / target).clamp(0.0, 1.0).toDouble() : ((elapsed % 3600000) / 3600000);
            final isBreak = t.active && t.phase != 'focus';
            final color = isBreak ? AppColors.green : context.cs.primary;
            final label = !t.active ? 'آماده شروع' : isBreak ? (t.phase == 'long' ? 'استراحت بلند' : 'استراحت کوتاه') : (!t.running && t.mode == 'pomo' && elapsed == 0 ? 'آماده دوره بعدی' : 'تمرکز');
            return Center(
              child: SizedBox(
                width: 260, height: 260,
                child: CustomPaint(
                  painter: _RingPainter(progress: progress, color: color, track: tint(color, 0.15)),
                  child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(_mmss(shown), style: const TextStyle(fontSize: 46, fontWeight: FontWeight.w800, fontFeatures: [FontFeature.tabularFigures()])),
                    Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w700)),
                    if (t.active && t.mode == 'pomo') Padding(padding: const EdgeInsets.only(top: 4), child: Text('دوره‌های کامل: ${fa(t.pomodoros)}', style: TextStyle(color: context.muted, fontSize: 12))),
                    if (t.active && t.mode == 'free') Padding(padding: const EdgeInsets.only(top: 4), child: Text(t.running ? 'در حال مطالعه' : 'متوقف شده', style: TextStyle(color: context.muted, fontSize: 12))),
                  ])),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 18),
        _controls(t),
        const SectionTitle('امروز'),
        AppCard(child: Row(children: [
          const Icon(Icons.local_fire_department_rounded, color: AppColors.yellow),
          const SizedBox(width: 10),
          Expanded(child: Text('مجموع مطالعه امروز: ${durationText(todaySec)}', style: const TextStyle(fontWeight: FontWeight.w700))),
        ])),
        const SizedBox(height: 8),
        if (today.isEmpty) Padding(padding: const EdgeInsets.all(8), child: Text('هنوز جلسه‌ای امروز ذخیره نشده است.', style: TextStyle(color: context.muted))),
        for (final e in today)
          ListTile(
            dense: true,
            leading: Icon(e.kind == 'pomodoro' ? Icons.timelapse_rounded : Icons.timer_outlined, color: context.cs.primary),
            title: Text('${durationText(e.durationSec)}${e.courseId != null && cm[e.courseId] != null ? ' • ${cm[e.courseId]!.name}' : ''}'),
            subtitle: Text('${hm(e.startedAt)} تا ${hm(e.endedAt)}'),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () async {
                if (!await confirmDialog(context, 'حذف جلسه', 'این جلسه مطالعه حذف شود؟', confirm: 'حذف', danger: true)) return;
                await ref.read(dbProvider).delete('study_sessions', e.id!);
                await ref.read(changesProvider)();
              },
            ),
          ),
      ]),
    );
  }

  Widget _controls(TimerState t) {
    final n = ref.read(timerProvider.notifier);
    if (!t.active) {
      return FilledButton.icon(onPressed: () => n.start(mode: mode, courseId: courseId), icon: const Icon(Icons.play_arrow_rounded), label: const Text('شروع مطالعه'));
    }
    final waitingFocus = t.mode == 'pomo' && t.phase == 'focus' && !t.running && t.phaseElapsedMs == 0;
    return Row(children: [
      Expanded(
        child: FilledButton.icon(
          onPressed: waitingFocus ? n.startNextFocus : (t.running ? n.pause : n.resume),
          icon: Icon(t.running ? Icons.pause_rounded : Icons.play_arrow_rounded),
          label: Text(waitingFocus ? 'شروع دوره بعدی' : (t.running ? 'توقف' : 'ادامه')),
        ),
      ),
      if (t.mode == 'pomo' && t.phase != 'focus') ...[
        const SizedBox(width: 10),
        OutlinedButton(onPressed: n.startNextFocus, child: const Text('رد کردن استراحت')),
      ],
      const SizedBox(width: 10),
      OutlinedButton.icon(onPressed: _finish, icon: const Icon(Icons.stop_rounded), label: const Text('پایان جلسه')),
    ]);
  }

  Future<void> _settings(BuildContext context) async {
    final st = ref.read(settingsProvider);
    int focus = st.focusMin, sb = st.shortBreakMin, lb = st.longBreakMin, cyc = st.cycles;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => StatefulBuilder(
        builder: (c, setS) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('تنظیم زمان‌های پومودورو', style: Theme.of(c).textTheme.titleMedium),
            _stepper('مدت تمرکز (دقیقه)', focus, 5, 120, (v) => setS(() => focus = v)),
            _stepper('استراحت کوتاه (دقیقه)', sb, 1, 30, (v) => setS(() => sb = v)),
            _stepper('استراحت بلند (دقیقه)', lb, 5, 60, (v) => setS(() => lb = v)),
            _stepper('تعداد دوره تا استراحت بلند', cyc, 2, 8, (v) => setS(() => cyc = v)),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () async {
                final sn = ref.read(settingsProvider.notifier);
                await sn.put('focus', focus); await sn.put('short', sb); await sn.put('long', lb); await sn.put('cycles', cyc);
                if (c.mounted) Navigator.pop(c);
              },
              child: const Text('ذخیره'),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _stepper(String label, int v, int min, int max, ValueChanged<int> f) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Expanded(child: Text(label)),
          IconButton(onPressed: v > min ? () => f(v - 1) : null, icon: const Icon(Icons.remove_circle_outline_rounded)),
          SizedBox(width: 36, child: Center(child: Text(fa(v), style: const TextStyle(fontWeight: FontWeight.w800)))),
          IconButton(onPressed: v < max ? () => f(v + 1) : null, icon: const Icon(Icons.add_circle_outline_rounded)),
        ]),
      );
}

bool sameDayD(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress, required this.color, required this.track});
  final double progress;
  final Color color, track;
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 12;
    final p = Paint()..style = PaintingStyle.stroke..strokeWidth = 16..strokeCap = StrokeCap.round;
    canvas.drawCircle(c, r, p..color = track);
    canvas.drawArc(Rect.fromCircle(center: c, radius: r), -pi / 2, 2 * pi * progress, false, p..color = color);
  }

  @override
  bool shouldRepaint(_RingPainter o) => o.progress != progress || o.color != color || o.track != track;
}
