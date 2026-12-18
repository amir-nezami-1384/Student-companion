import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers.dart';
import '../../data/models.dart';

/// وضعیت تایمر مطالعه. بر پایه زمان واقعی (timestamp) نگهداری می‌شود،
/// پس با بستن و بازکردن برنامه از بین نمی‌رود.
class TimerState {
  const TimerState({
    this.active = false, this.running = false, this.mode = 'free', this.phase = 'focus', this.courseId,
    this.sessionStartMs = 0, this.phaseElapsedMs = 0, this.runStartMs = 0, this.phaseTargetMs = 0,
    this.focusDoneMs = 0, this.pomodoros = 0, this.focusInCycle = 0,
  });
  final bool active, running;
  final String mode, phase; // mode: free|pomo ; phase: focus|short|long
  final int? courseId;
  final int sessionStartMs, phaseElapsedMs, runStartMs, phaseTargetMs, focusDoneMs, pomodoros, focusInCycle;

  int elapsedMs(int now) => phaseElapsedMs + (running ? now - runStartMs : 0);
  int focusTotalMs(int now) => focusDoneMs + (phase == 'focus' ? elapsedMs(now) : 0);

  TimerState copy({bool? active, bool? running, String? mode, String? phase, int? courseId, bool clearCourse = false, int? sessionStartMs, int? phaseElapsedMs, int? runStartMs, int? phaseTargetMs, int? focusDoneMs, int? pomodoros, int? focusInCycle}) => TimerState(
        active: active ?? this.active, running: running ?? this.running, mode: mode ?? this.mode, phase: phase ?? this.phase,
        courseId: clearCourse ? null : (courseId ?? this.courseId),
        sessionStartMs: sessionStartMs ?? this.sessionStartMs, phaseElapsedMs: phaseElapsedMs ?? this.phaseElapsedMs,
        runStartMs: runStartMs ?? this.runStartMs, phaseTargetMs: phaseTargetMs ?? this.phaseTargetMs,
        focusDoneMs: focusDoneMs ?? this.focusDoneMs, pomodoros: pomodoros ?? this.pomodoros, focusInCycle: focusInCycle ?? this.focusInCycle,
      );

  Map<String, Object?> toJson() => {'active': active, 'running': running, 'mode': mode, 'phase': phase, 'courseId': courseId, 'sessionStartMs': sessionStartMs, 'phaseElapsedMs': phaseElapsedMs, 'runStartMs': runStartMs, 'phaseTargetMs': phaseTargetMs, 'focusDoneMs': focusDoneMs, 'pomodoros': pomodoros, 'focusInCycle': focusInCycle};

  factory TimerState.fromJson(Map<String, dynamic> j) => TimerState(
        active: j['active'] == true, running: j['running'] == true, mode: (j['mode'] as String?) ?? 'free', phase: (j['phase'] as String?) ?? 'focus',
        courseId: (j['courseId'] as num?)?.toInt(), sessionStartMs: (j['sessionStartMs'] as num?)?.toInt() ?? 0,
        phaseElapsedMs: (j['phaseElapsedMs'] as num?)?.toInt() ?? 0, runStartMs: (j['runStartMs'] as num?)?.toInt() ?? 0,
        phaseTargetMs: (j['phaseTargetMs'] as num?)?.toInt() ?? 0, focusDoneMs: (j['focusDoneMs'] as num?)?.toInt() ?? 0,
        pomodoros: (j['pomodoros'] as num?)?.toInt() ?? 0, focusInCycle: (j['focusInCycle'] as num?)?.toInt() ?? 0,
      );
}

class TimerNotifier extends Notifier<TimerState> {
  Timer? _ticker;

  @override
  TimerState build() {
    ref.onDispose(() => _ticker?.cancel());
    TimerState s = const TimerState();
    final raw = ref.read(initialSettingsProvider).m['timer_state'];
    if (raw != null) {
      try { s = TimerState.fromJson(jsonDecode(raw) as Map<String, dynamic>); } catch (_) {}
    }
    if (s.active && s.running) {
      Future.microtask(() { _startTicker(); _advance(); });
    }
    return s;
  }

  int get _now => DateTime.now().millisecondsSinceEpoch;

  Future<void> _persist() => ref.read(dbProvider).saveSetting('timer_state', jsonEncode(state.toJson()));

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _advance());
  }

  Future<void> start({required String mode, int? courseId}) async {
    final s = ref.read(settingsProvider);
    final now = _now;
    final target = mode == 'pomo' ? s.focusMin * 60000 : 0;
    state = TimerState(active: true, running: true, mode: mode, phase: 'focus', courseId: courseId, sessionStartMs: now, runStartMs: now, phaseTargetMs: target);
    _startTicker();
    await _persist();
    if (mode == 'pomo') {
      await ref.read(notifProvider).scheduleTimerEnd(DateTime.fromMillisecondsSinceEpoch(now + target), 'پایان دوره مطالعه', 'آفرین! وقت استراحت است.');
    }
  }

  Future<void> pause() async {
    if (!state.active || !state.running) return;
    state = state.copy(running: false, phaseElapsedMs: state.elapsedMs(_now));
    _ticker?.cancel();
    await ref.read(notifProvider).cancelTimerEnd();
    await _persist();
  }

  Future<void> resume() async {
    if (!state.active || state.running) return;
    final now = _now;
    state = state.copy(running: true, runStartMs: now);
    _startTicker();
    await _persist();
    if (state.mode == 'pomo') {
      final remain = state.phaseTargetMs - state.phaseElapsedMs;
      await ref.read(notifProvider).scheduleTimerEnd(DateTime.fromMillisecondsSinceEpoch(now + remain), 'پایان دوره', state.phase == 'focus' ? 'وقت استراحت است.' : 'استراحت تمام شد؛ دوره بعدی را شروع کن.');
    }
  }

  /// پایان دوره استراحت و شروع دوره تمرکز بعدی (یا رد کردن استراحت).
  Future<void> startNextFocus() async {
    final s = ref.read(settingsProvider);
    final now = _now;
    state = state.copy(phase: 'focus', running: true, phaseElapsedMs: 0, runStartMs: now, phaseTargetMs: s.focusMin * 60000);
    _startTicker();
    await _persist();
    await ref.read(notifProvider).scheduleTimerEnd(DateTime.fromMillisecondsSinceEpoch(now + s.focusMin * 60000), 'پایان دوره مطالعه', 'وقت استراحت است.');
  }

  /// پایان جلسه. اگر حداقل یک دقیقه مطالعه شده باشد ذخیره می‌شود؛ خروجی: مدت ذخیره‌شده (ثانیه) یا null.
  Future<int?> finish() async {
    if (!state.active) return null;
    final now = _now;
    int? saved;
    if (state.mode == 'free') {
      final ms = state.elapsedMs(now);
      if (ms >= 60000) saved = await _save(state.sessionStartMs, now, ms, 'free', 0);
    } else if (state.phase == 'focus') {
      final ms = state.elapsedMs(now);
      if (ms >= 60000) saved = await _save(now - ms, now, ms, 'pomodoro', 0);
    }
    _ticker?.cancel();
    state = TimerState(courseId: state.courseId);
    await ref.read(notifProvider).cancelTimerEnd();
    await _persist();
    return saved;
  }

  Future<int> _save(int startMs, int endMs, int durMs, String kind, int pomos) async {
    await ref.read(dbProvider).insert('study_sessions', StudySession(
      courseId: state.courseId, startedAt: DateTime.fromMillisecondsSinceEpoch(startMs), endedAt: DateTime.fromMillisecondsSinceEpoch(endMs),
      durationSec: durMs ~/ 1000, kind: kind, pomodoros: pomos).toMap());
    ref.read(revProvider.notifier).bump();
    return durMs ~/ 1000;
  }

  void _advance() {
    if (!state.active || !state.running || state.mode != 'pomo') return;
    final now = _now;
    if (state.elapsedMs(now) < state.phaseTargetMs) return;
    final s = ref.read(settingsProvider);
    if (state.phase == 'focus') {
      _save(now - state.phaseTargetMs, now, state.phaseTargetMs, 'pomodoro', 1);
      final inCycle = state.focusInCycle + 1;
      final isLong = inCycle >= s.cycles;
      final breakMs = (isLong ? s.longBreakMin : s.shortBreakMin) * 60000;
      state = state.copy(
        phase: isLong ? 'long' : 'short', phaseElapsedMs: 0, runStartMs: now, phaseTargetMs: breakMs, running: true,
        focusDoneMs: state.focusDoneMs + state.phaseTargetMs, pomodoros: state.pomodoros + 1, focusInCycle: isLong ? 0 : inCycle,
      );
      ref.read(notifProvider).scheduleTimerEnd(DateTime.fromMillisecondsSinceEpoch(now + breakMs), 'استراحت تمام شد', 'دوره بعدی را شروع کن.');
    } else {
      _ticker?.cancel();
      state = state.copy(phase: 'focus', running: false, phaseElapsedMs: 0, phaseTargetMs: s.focusMin * 60000);
    }
    HapticFeedback.heavyImpact();
    _persist();
  }
}

final timerProvider = NotifierProvider<TimerNotifier, TimerState>(TimerNotifier.new);
