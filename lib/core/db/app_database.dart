import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../../data/models.dart';

/// لایه دسترسی به دیتابیس SQLite محلی.
/// برای تغییرات آینده: schemaVersion را زیاد کنید و منطق را در [_onUpgrade] اضافه کنید.
class AppDatabase {
  AppDatabase(this.db);
  final Database db;

  static const schemaVersion = 1;
  static const nowMs = "(CAST(strftime('%s','now') AS INTEGER) * 1000)";

  static Future<AppDatabase> open({String? path, DatabaseFactory? factory}) async {
    final f = factory ?? databaseFactory;
    final p = path ?? join(await f.getDatabasesPath(), 'student_companion.db');
    final db = await f.openDatabase(
      p,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
    return AppDatabase(db);
  }

  static Future<void> _onCreate(Database db, int version) async {
    final b = db.batch();
    b.execute('''CREATE TABLE semesters(
      id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT NOT NULL,
      is_current INTEGER NOT NULL DEFAULT 0, created_at INTEGER NOT NULL DEFAULT $nowMs)''');
    b.execute('''CREATE TABLE courses(
      id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, teacher TEXT NOT NULL DEFAULT '',
      credits REAL NOT NULL, color INTEGER NOT NULL, description TEXT NOT NULL DEFAULT '',
      semester_id INTEGER REFERENCES semesters(id) ON DELETE SET NULL,
      created_at INTEGER NOT NULL DEFAULT $nowMs)''');
    b.execute('''CREATE TABLE course_schedules(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      course_id INTEGER NOT NULL REFERENCES courses(id) ON DELETE CASCADE,
      weekday INTEGER NOT NULL, start_min INTEGER NOT NULL, end_min INTEGER NOT NULL,
      location TEXT NOT NULL DEFAULT '')''');
    b.execute('''CREATE TABLE tasks(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      course_id INTEGER REFERENCES courses(id) ON DELETE CASCADE,
      title TEXT NOT NULL, description TEXT NOT NULL DEFAULT '', due_at INTEGER NOT NULL,
      priority INTEGER NOT NULL DEFAULT 1, status INTEGER NOT NULL DEFAULT 0,
      completed_at INTEGER, reminder_min INTEGER, created_at INTEGER NOT NULL DEFAULT $nowMs)''');
    b.execute('''CREATE TABLE exams(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      course_id INTEGER NOT NULL REFERENCES courses(id) ON DELETE CASCADE,
      title TEXT NOT NULL, exam_at INTEGER NOT NULL, duration_min INTEGER NOT NULL DEFAULT 90,
      location TEXT NOT NULL DEFAULT '', description TEXT NOT NULL DEFAULT '',
      reminder_min INTEGER, created_at INTEGER NOT NULL DEFAULT $nowMs)''');
    b.execute('''CREATE TABLE events(
      id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT NOT NULL, description TEXT NOT NULL DEFAULT '',
      start_at INTEGER NOT NULL, end_at INTEGER NOT NULL, color INTEGER NOT NULL,
      reminder_min INTEGER, created_at INTEGER NOT NULL DEFAULT $nowMs)''');
    // نمره‌ها عنوان و واحد را نگه می‌دارند؛ با حذف درس، تاریخچه معدل حفظ می‌شود (course_id = NULL).
    b.execute('''CREATE TABLE grades(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      semester_id INTEGER NOT NULL REFERENCES semesters(id) ON DELETE CASCADE,
      course_id INTEGER REFERENCES courses(id) ON DELETE SET NULL,
      title TEXT NOT NULL, credits REAL NOT NULL, score REAL NOT NULL,
      provisional INTEGER NOT NULL DEFAULT 0, created_at INTEGER NOT NULL DEFAULT $nowMs)''');
    b.execute('''CREATE TABLE study_sessions(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      course_id INTEGER REFERENCES courses(id) ON DELETE SET NULL,
      started_at INTEGER NOT NULL, ended_at INTEGER NOT NULL, duration_sec INTEGER NOT NULL,
      kind TEXT NOT NULL DEFAULT 'free', pomodoros INTEGER NOT NULL DEFAULT 0)''');
    b.execute('''CREATE TABLE notes(
      id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT NOT NULL, body TEXT NOT NULL DEFAULT '',
      course_id INTEGER REFERENCES courses(id) ON DELETE SET NULL,
      category TEXT NOT NULL DEFAULT '', created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)''');
    b.execute('CREATE TABLE user_settings(key TEXT PRIMARY KEY, value TEXT NOT NULL)');
    b.execute('''CREATE TABLE backup_metadata(
      id INTEGER PRIMARY KEY AUTOINCREMENT, kind TEXT NOT NULL, path TEXT, size_bytes INTEGER,
      created_at INTEGER NOT NULL, ok INTEGER NOT NULL, message TEXT)''');
    b.execute('CREATE INDEX idx_tasks_due ON tasks(due_at)');
    b.execute('CREATE INDEX idx_exams_at ON exams(exam_at)');
    b.execute('CREATE INDEX idx_sessions_start ON study_sessions(started_at)');
    b.execute('CREATE INDEX idx_slots_course ON course_schedules(course_id)');
    b.execute('CREATE INDEX idx_notes_course ON notes(course_id)');
    await b.commit(noResult: true);
  }

  static Future<void> _onUpgrade(Database db, int oldV, int newV) async {
    // مهاجرت‌های آینده: if (oldV < 2) { await db.execute('ALTER TABLE ...'); }
  }

  // ---------- عمومی ----------
  Future<int> insert(String t, DbRow m) => db.insert(t, m);
  Future<void> update(String t, int id, DbRow m) => db.update(t, m, where: 'id = ?', whereArgs: [id]);
  Future<void> delete(String t, int id) => db.delete(t, where: 'id = ?', whereArgs: [id]);

  // ---------- خواندن ----------
  Future<List<Semester>> semesters() async =>
      (await db.query('semesters', orderBy: 'is_current DESC, id DESC')).map(Semester.fromMap).toList();
  Future<List<Course>> courses() async =>
      (await db.query('courses', orderBy: 'name COLLATE NOCASE')).map(Course.fromMap).toList();
  Future<List<CourseSlot>> slots() async =>
      (await db.query('course_schedules', orderBy: 'weekday, start_min')).map(CourseSlot.fromMap).toList();
  Future<List<Task>> tasks() async => (await db.query('tasks', orderBy: 'due_at')).map(Task.fromMap).toList();
  Future<List<Exam>> exams() async => (await db.query('exams', orderBy: 'exam_at')).map(Exam.fromMap).toList();
  Future<List<AppEvent>> events() async => (await db.query('events', orderBy: 'start_at')).map(AppEvent.fromMap).toList();
  Future<List<GradeEntry>> grades() async => (await db.query('grades', orderBy: 'id')).map(GradeEntry.fromMap).toList();
  Future<List<StudySession>> sessions() async =>
      (await db.query('study_sessions', orderBy: 'started_at DESC')).map(StudySession.fromMap).toList();
  Future<List<Note>> notes() async => (await db.query('notes', orderBy: 'updated_at DESC')).map(Note.fromMap).toList();

  Future<Map<String, int>> courseRelatedCounts(int id) async {
    Future<int> c(String t) async =>
        Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM $t WHERE course_id = ?', [id])) ?? 0;
    return {
      'slots': await c('course_schedules'),
      'tasks': await c('tasks'),
      'exams': await c('exams'),
      'grades': await c('grades'),
      'notes': await c('notes'),
      'sessions': await c('study_sessions'),
    };
  }

  Future<void> setCurrentSemester(int id) async {
    await db.transaction((txn) async {
      await txn.update('semesters', {'is_current': 0});
      await txn.update('semesters', {'is_current': 1}, where: 'id = ?', whereArgs: [id]);
    });
  }

  // ---------- تنظیمات ----------
  Future<Map<String, String>> loadSettings() async {
    final rows = await db.query('user_settings');
    return {for (final r in rows) r['key'] as String: r['value'] as String};
  }

  Future<void> saveSetting(String key, String value) =>
      db.insert('user_settings', {'key': key, 'value': value}, conflictAlgorithm: ConflictAlgorithm.replace);

  Future<void> wipeAll() async {
    await db.transaction((txn) async {
      for (final t in ['notes', 'study_sessions', 'grades', 'events', 'exams', 'tasks', 'course_schedules', 'courses', 'semesters']) {
        await txn.delete(t);
      }
      await txn.delete('user_settings', where: "key IN ('timer_state')");
    });
  }

  Future<void> addBackupMeta(String kind, String? path, int size, bool ok, String message) =>
      db.insert('backup_metadata', {'kind': kind, 'path': path, 'size_bytes': size, 'created_at': DateTime.now().millisecondsSinceEpoch, 'ok': ok ? 1 : 0, 'message': message});

  Future<void> close() => db.close();
}
