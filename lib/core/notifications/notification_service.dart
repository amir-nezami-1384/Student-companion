import 'dart:convert';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../db/app_database.dart';
import '../settings.dart';
import '../utils/fa.dart';
import '../utils/time_utils.dart';

/// اعلان‌های محلی (بدون نیاز به اینترنت).
/// شناسه‌ها: کلاس ۱۰۰۰۰۰+، امتحان ۲۰۰۰۰۰+، تکلیف ۳۰۰۰۰۰+، رویداد ۴۰۰۰۰۰+، یادآور مطالعه ۵۰۰۰۰۰، پایان تایمر ۶۰۰۰۰۰.
class NotificationService {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  static const timerId = 600000;

  static const _channels = {
    'classes': 'یادآوری کلاس‌ها',
    'exams': 'یادآوری امتحانات',
    'tasks': 'یادآوری تکالیف و رویدادها',
    'study': 'اهداف و تایمر مطالعه',
  };

  Future<void> init() async {
    try {
      tzdata.initializeTimeZones();
      try {
        final name = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(name));
      } catch (_) {
        tz.setLocalLocation(tz.getLocation('Asia/Tehran'));
      }
      const init = InitializationSettings(android: AndroidInitializationSettings('@drawable/ic_stat_notify'));
      await _plugin.initialize(init);
      _ready = true;
    } catch (_) {
      _ready = false; // برنامه بدون اعلان هم کار می‌کند
    }
  }

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  Future<bool> requestPermission() async => (await _android?.requestNotificationsPermission()) ?? false;
  Future<bool> isPermitted() async => (await _android?.areNotificationsEnabled()) ?? false;

  NotificationDetails _details(String channel) => NotificationDetails(
        android: AndroidNotificationDetails(
          'sc_$channel', _channels[channel]!,
          importance: Importance.high, priority: Priority.high, icon: '@drawable/ic_stat_notify',
        ),
      );

  Future<void> _schedule(int id, String title, String body, DateTime when, String channel, {DateTimeComponents? repeat}) async {
    await _plugin.zonedSchedule(
      id, title, body, tz.TZDateTime.from(when, tz.local), _details(channel),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: repeat,
    );
  }

  Future<void> scheduleTimerEnd(DateTime at, String title, String body) async {
    if (!_ready || !at.isAfter(DateTime.now())) return;
    try { await _schedule(timerId, title, body, at, 'study'); } catch (_) {}
  }

  Future<void> cancelTimerEnd() async {
    if (_ready) await _plugin.cancel(timerId);
  }

  /// همه یادآوری‌ها را از روی دیتابیس دوباره می‌سازد (به‌جز اعلان پایان تایمر).
  Future<void> rescheduleAll(AppDatabase db, AppSettings s) async {
    if (!_ready) return;
    try {
      for (final p in await _plugin.pendingNotificationRequests()) {
        if (p.id != timerId) await _plugin.cancel(p.id);
      }
      if (!s.notifEnabled) return;
      final now = DateTime.now();
      final courses = {for (final c in await db.courses()) c.id!: c};

      if (s.notifClasses) {
        for (final sl in await db.slots()) {
          final c = courses[sl.courseId];
          if (c == null) continue;
          final lead = (sl.startMin - s.classLeadMin).clamp(0, 24 * 60 - 1).toInt();
          final when = nextWeekly(sl.weekday, lead, now);
          await _schedule(100000 + sl.id!, 'کلاس ${c.name}',
              'شروع ${minToHm(sl.startMin)}${sl.location.isEmpty ? '' : ' • ${sl.location}'}', when, 'classes',
              repeat: DateTimeComponents.dayOfWeekAndTime);
        }
      }
      if (s.notifExams) {
        for (final e in await db.exams()) {
          if (e.reminderMin == null) continue;
          final when = e.examAt.subtract(Duration(minutes: e.reminderMin!));
          if (!when.isAfter(now)) continue;
          await _schedule(200000 + e.id!, 'امتحان ${courses[e.courseId]?.name ?? ''}',
              '${e.title} • ${jDateTime(e.examAt)}${e.location.isEmpty ? '' : ' • ${e.location}'}', when, 'exams');
        }
      }
      if (s.notifTasks) {
        for (final t in await db.tasks()) {
          if (t.done || t.reminderMin == null) continue;
          final when = t.dueAt.subtract(Duration(minutes: t.reminderMin!));
          if (!when.isAfter(now)) continue;
          await _schedule(300000 + t.id!, 'موعد تکلیف نزدیک است', '${t.title} • ${jDateTime(t.dueAt)}', when, 'tasks');
        }
        for (final ev in await db.events()) {
          if (ev.reminderMin == null) continue;
          final when = ev.startAt.subtract(Duration(minutes: ev.reminderMin!));
          if (!when.isAfter(now)) continue;
          await _schedule(400000 + ev.id!, ev.title, 'شروع ${jDateTime(ev.startAt)}', when, 'tasks');
        }
      }
      if (s.notifStudy) {
        await _schedule(500000, 'وقت مطالعه است 📚', 'هدف امروز: ${durationText(s.dailyGoalMin * 60)}',
            nextDaily(s.studyRemindMin, now), 'study', repeat: DateTimeComponents.time);
      }
    } catch (_) {}
  }
}

Map<String, dynamic>? decodeJson(String? s) {
  if (s == null || s.isEmpty) return null;
  try { return jsonDecode(s) as Map<String, dynamic>; } catch (_) { return null; }
}
