import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:student_companion/core/backup/backup_service.dart';
import 'package:student_companion/core/db/app_database.dart';
import 'package:student_companion/data/models.dart';

void main() {
  sqfliteFfiInit();
  late AppDatabase db;

  setUp(() async {
    db = await AppDatabase.open(path: inMemoryDatabasePath, factory: databaseFactoryFfi);
  });
  tearDown(() => db.close());

  Future<int> course() => db.insert('courses', const Course(name: 'فیزیک', credits: 3, color: 0xFF7566D9).toMap());

  test('حذف درس: وابسته‌ها حذف و یادداشت/جلسه/نمره حفظ می‌شوند', () async {
    final sem = await db.insert('semesters', const Semester(title: 'ترم ۱').toMap());
    final c = await course();
    await db.insert('course_schedules', CourseSlot(courseId: c, weekday: 0, startMin: 480, endMin: 600).toMap());
    await db.insert('tasks', Task(courseId: c, title: 't', dueAt: DateTime(2030)).toMap());
    await db.insert('exams', Exam(courseId: c, title: 'e', examAt: DateTime(2030)).toMap());
    await db.insert('notes', Note(title: 'n', body: 'b', courseId: c, createdAt: DateTime(2024), updatedAt: DateTime(2024)).toMap());
    await db.insert('study_sessions', StudySession(courseId: c, startedAt: DateTime(2024), endedAt: DateTime(2024), durationSec: 600).toMap());
    await db.insert('grades', GradeEntry(semesterId: sem, courseId: c, title: 'فیزیک', credits: 3, score: 17).toMap());

    await db.delete('courses', c);

    expect(await db.slots(), isEmpty);
    expect(await db.tasks(), isEmpty);
    expect(await db.exams(), isEmpty);
    final notes = await db.notes();
    expect(notes.length, 1);
    expect(notes.first.courseId, isNull);
    expect((await db.sessions()).single.courseId, isNull);
    final g = (await db.grades()).single;
    expect(g.courseId, isNull);
    expect(g.score, 17);
  });

  test('حذف ترم نمره‌های آن را حذف می‌کند ولی درس‌ها می‌مانند', () async {
    final sem = await db.insert('semesters', const Semester(title: 'ترم ۱').toMap());
    final c = await db.insert('courses', Course(name: 'x', credits: 2, color: 1, semesterId: sem).toMap());
    await db.insert('grades', GradeEntry(semesterId: sem, title: 'x', credits: 2, score: 15).toMap());
    await db.delete('semesters', sem);
    expect(await db.grades(), isEmpty);
    expect((await db.courses()).single.id, c);
    expect((await db.courses()).single.semesterId, isNull);
  });

  test('تنظیمات ذخیره و بازیابی می‌شوند', () async {
    await db.saveSetting('theme', 'dark');
    await db.saveSetting('theme', 'light');
    expect((await db.loadSettings())['theme'], 'light');
  });

  test('پشتیبان → بازیابی: داده‌ها یکسان برمی‌گردند', () async {
    final c = await course();
    await db.insert('tasks', Task(courseId: c, title: 'تمرین ۱', dueAt: DateTime(2030, 1, 1)).toMap());
    final svc = BackupService(db);
    final json = await svc.toJson();
    expect(BackupService.validate(json).ok, isTrue);

    await db.wipeAll();
    expect(await db.courses(), isEmpty);
    await svc.restore(json);
    expect((await db.courses()).single.name, 'فیزیک');
    expect((await db.tasks()).single.title, 'تمرین ۱');
  });

  test('بازیابی فایل نامعتبر اطلاعات فعلی را حذف نمی‌کند', () async {
    await course();
    final svc = BackupService(db);
    final bad = jsonEncode({'format': 'x'});
    await expectLater(svc.restore(bad), throwsA(isA<FormatException>()));
    expect(await db.courses(), hasLength(1));
  });

  test('نمره‌ی نامعتبر در فایل، بازیابی را قبل از هر تغییری متوقف می‌کند', () async {
    await course();
    final svc = BackupService(db);
    final m = jsonDecode(await svc.toJson()) as Map<String, dynamic>;
    (m['tables']['grades'] as List).add({'id': 5, 'semester_id': 99, 'title': 'x', 'credits': 3, 'score': 10});
    await expectLater(svc.restore(jsonEncode(m)), throwsA(isA<FormatException>()));
    expect(await db.courses(), hasLength(1));
  });
}
