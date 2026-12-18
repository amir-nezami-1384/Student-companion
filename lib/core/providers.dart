import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/calendar.dart';
import '../data/models.dart';
import 'db/app_database.dart';
import 'notifications/notification_service.dart';
import 'settings.dart';

final dbProvider = Provider<AppDatabase>((ref) => throw UnimplementedError('db not initialised'));
final notifProvider = Provider<NotificationService>((ref) => throw UnimplementedError());
final initialSettingsProvider = Provider<AppSettings>((ref) => throw UnimplementedError());

/// شمارنده تغییر داده‌ها: با هر نوشتن در دیتابیس زیاد می‌شود و همه فهرست‌ها دوباره بارگیری می‌شوند.
class RevNotifier extends Notifier<int> {
  @override
  int build() => 0;
  void bump() => state++;
}

final revProvider = NotifierProvider<RevNotifier, int>(RevNotifier.new);

class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.watch(initialSettingsProvider);

  Future<void> put(String key, Object value) async {
    state = state.put(key, value);
    await ref.read(dbProvider).saveSetting(key, state.m[key]!);
  }

  Future<void> reload() async => state = AppSettings(await ref.read(dbProvider).loadSettings());
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);

/// بعد از هر تغییر داده صدا بزنید: فهرست‌ها را تازه و یادآوری‌ها را دوباره زمان‌بندی می‌کند.
final changesProvider = Provider<Future<void> Function()>((ref) => () async {
      ref.read(revProvider.notifier).bump();
      await ref.read(notifProvider).rescheduleAll(ref.read(dbProvider), ref.read(settingsProvider));
    });


final coursesProvider = FutureProvider.autoDispose<List<Course>>((ref) { ref.watch(revProvider); return ref.watch(dbProvider).courses(); });
final slotsProvider = FutureProvider.autoDispose<List<CourseSlot>>((ref) { ref.watch(revProvider); return ref.watch(dbProvider).slots(); });
final tasksProvider = FutureProvider.autoDispose<List<Task>>((ref) { ref.watch(revProvider); return ref.watch(dbProvider).tasks(); });
final examsProvider = FutureProvider.autoDispose<List<Exam>>((ref) { ref.watch(revProvider); return ref.watch(dbProvider).exams(); });
final semestersProvider = FutureProvider.autoDispose<List<Semester>>((ref) { ref.watch(revProvider); return ref.watch(dbProvider).semesters(); });
final gradesProvider = FutureProvider.autoDispose<List<GradeEntry>>((ref) { ref.watch(revProvider); return ref.watch(dbProvider).grades(); });
final sessionsProvider = FutureProvider.autoDispose<List<StudySession>>((ref) { ref.watch(revProvider); return ref.watch(dbProvider).sessions(); });
final notesProvider = FutureProvider.autoDispose<List<Note>>((ref) { ref.watch(revProvider); return ref.watch(dbProvider).notes(); });

final calendarDataProvider = FutureProvider.autoDispose<CalendarData>((ref) async {
  ref.watch(revProvider);
  final db = ref.watch(dbProvider);
  final courses = await db.courses();
  final slots = await db.slots();
  final tasks = await db.tasks();
  final exams = await db.exams();
  final events = await db.events();
  return CalendarData(courses: courses, slots: slots, tasks: tasks, exams: exams, events: events);
});
