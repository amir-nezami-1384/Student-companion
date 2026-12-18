import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import '../db/app_database.dart';

class BackupCheck {
  const BackupCheck(this.ok, this.error, {this.counts = const {}, this.createdAt});
  final bool ok;
  final String? error;
  final Map<String, int> counts;
  final DateTime? createdAt;
}

/// پشتیبان‌گیری و بازیابی. قالب فایل (JSON) در docs/BACKUP_FORMAT.md مستند شده است.
class BackupService {
  BackupService(this.db);
  final AppDatabase db;

  static const format = 'student-companion-backup';
  static const formatVersion = 1;
  static const tables = ['semesters', 'courses', 'course_schedules', 'tasks', 'exams', 'events', 'grades', 'study_sessions', 'notes', 'user_settings'];
  static const _volatileKeys = ['timer_state', 'last_auto_backup'];

  static const _required = <String, List<String>>{
    'semesters': ['id', 'title'],
    'courses': ['id', 'name', 'credits', 'color'],
    'course_schedules': ['id', 'course_id', 'weekday', 'start_min', 'end_min'],
    'tasks': ['id', 'title', 'due_at', 'priority', 'status'],
    'exams': ['id', 'course_id', 'title', 'exam_at'],
    'events': ['id', 'title', 'start_at', 'end_at', 'color'],
    'grades': ['id', 'semester_id', 'title', 'credits', 'score'],
    'study_sessions': ['id', 'started_at', 'ended_at', 'duration_sec'],
    'notes': ['id', 'title', 'body', 'created_at', 'updated_at'],
    'user_settings': ['key', 'value'],
  };

  Future<Map<String, Object?>> build() async {
    final data = <String, Object?>{};
    for (final t in tables) {
      var rows = await db.db.query(t);
      if (t == 'user_settings') rows = rows.where((r) => !_volatileKeys.contains(r['key'])).toList();
      data[t] = rows;
    }
    return {'format': format, 'version': formatVersion, 'db_version': AppDatabase.schemaVersion, 'created_at': DateTime.now().millisecondsSinceEpoch, 'tables': data};
  }

  Future<String> toJson() async => const JsonEncoder.withIndent(' ').convert(await build());

  /// اعتبارسنجی کامل قبل از بازیابی؛ هیچ تغییری در دیتابیس نمی‌دهد.
  static BackupCheck validate(String text) {
    Object? decoded;
    try {
      decoded = jsonDecode(text);
    } catch (_) {
      return const BackupCheck(false, 'فایل انتخاب‌شده فایل پشتیبان معتبر نیست (JSON نامعتبر).');
    }
    if (decoded is! Map || decoded['format'] != format) return const BackupCheck(false, 'این فایل متعلق به «همراه دانشجو» نیست.');
    final ver = decoded['version'];
    if (ver is! int || ver < 1) return const BackupCheck(false, 'نسخه فایل پشتیبان نامعتبر است.');
    if (ver > formatVersion) return const BackupCheck(false, 'این فایل با نسخه جدیدتری از برنامه ساخته شده است؛ ابتدا برنامه را به‌روزرسانی کنید.');
    final tb = decoded['tables'];
    if (tb is! Map) return const BackupCheck(false, 'ساختار فایل پشتیبان ناقص است.');

    final ids = <String, Set<int>>{};
    final counts = <String, int>{};
    for (final t in tables) {
      final rows = tb[t];
      if (rows is! List) return BackupCheck(false, 'بخش «$t» در فایل وجود ندارد یا خراب است.');
      counts[t] = rows.length;
      final seen = <int>{};
      for (final r in rows) {
        if (r is! Map) return BackupCheck(false, 'یک رکورد در بخش «$t» خراب است.');
        for (final k in _required[t]!) {
          if (r[k] == null) return BackupCheck(false, 'فیلد «$k» در بخش «$t» خالی است.');
        }
        if (t != 'user_settings') {
          final id = r['id'];
          if (id is! int || !seen.add(id)) return BackupCheck(false, 'شناسه نامعتبر یا تکراری در بخش «$t».');
        }
      }
      ids[t] = seen;
    }
    bool ref(String t, String col, String parent, {bool nullable = true}) {
      for (final r in tb[t] as List) {
        final v = (r as Map)[col];
        if (v == null) { if (nullable) continue; return false; }
        if (!ids[parent]!.contains(v)) return false;
      }
      return true;
    }
    final refs = [
      ref('courses', 'semester_id', 'semesters'),
      ref('course_schedules', 'course_id', 'courses', nullable: false),
      ref('tasks', 'course_id', 'courses'),
      ref('exams', 'course_id', 'courses', nullable: false),
      ref('grades', 'semester_id', 'semesters', nullable: false),
      ref('grades', 'course_id', 'courses'),
      ref('study_sessions', 'course_id', 'courses'),
      ref('notes', 'course_id', 'courses'),
    ];
    if (refs.contains(false)) return const BackupCheck(false, 'ارتباط بین اطلاعات (مثلاً درس‌ها و تکالیف) در فایل ناسازگار است.');
    for (final g in tb['grades'] as List) {
      final s = (g as Map)['score'], c = g['credits'];
      if (s is! num || s < 0 || s > 20 || c is! num || c <= 0) return const BackupCheck(false, 'نمره یا تعداد واحد نامعتبر در فایل وجود دارد.');
    }
    return BackupCheck(true, null, counts: counts, createdAt: decoded['created_at'] is int ? DateTime.fromMillisecondsSinceEpoch(decoded['created_at'] as int) : null);
  }

  /// بازیابی داخل یک تراکنش: اگر خطایی رخ دهد اطلاعات فعلی دست‌نخورده می‌ماند.
  Future<void> restore(String text) async {
    final check = validate(text);
    if (!check.ok) throw FormatException(check.error);
    final tb = (jsonDecode(text) as Map)['tables'] as Map;
    final cols = <String, Set<String>>{};
    for (final t in tables) {
      cols[t] = (await db.db.rawQuery('PRAGMA table_info($t)')).map((r) => r['name'] as String).toSet();
    }
    await db.db.transaction((txn) async {
      for (final t in tables.reversed) {
        if (t == 'user_settings') {
          await txn.delete(t, where: "key NOT IN ('timer_state','last_auto_backup')");
        } else {
          await txn.delete(t);
        }
      }
      for (final t in tables) {
        for (final r in tb[t] as List) {
          final row = <String, Object?>{for (final e in (r as Map).entries) if (cols[t]!.contains(e.key)) e.key as String: e.value};
          await txn.insert(t, row, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }
    });
  }

  Future<Directory> backupDir() async {
    final base = await getApplicationDocumentsDirectory();
    final d = Directory(p.join(base.path, 'backups'));
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  String _stamp() {
    final n = DateTime.now();
    String t(int v) => v.toString().padLeft(2, '0');
    return '${n.year}${t(n.month)}${t(n.day)}_${t(n.hour)}${t(n.minute)}${t(n.second)}';
  }

  String suggestedName() => 'student_companion_backup_${_stamp()}.json';

  /// پشتیبان خودکار در فضای خصوصی برنامه؛ فقط ۷ نسخه آخر نگه داشته می‌شود.
  Future<File?> writeAuto({String prefix = 'auto'}) async {
    try {
      final dir = await backupDir();
      final f = File(p.join(dir.path, '${prefix}_${_stamp()}.json'));
      final json = await toJson();
      await f.writeAsString(json, flush: true);
      await db.addBackupMeta(prefix, f.path, json.length, true, 'موفق');
      await db.saveSetting('last_auto_backup', DateTime.now().millisecondsSinceEpoch.toString());
      final files = (await dir.list().toList()).whereType<File>().where((e) => p.basename(e.path).startsWith('auto_')).toList()
        ..sort((a, b) => b.path.compareTo(a.path));
      for (final old in files.skip(7)) { await old.delete(); }
      return f;
    } catch (e) {
      await db.addBackupMeta(prefix, null, 0, false, '$e');
      return null;
    }
  }

  Future<List<File>> listLocal() async {
    final dir = await backupDir();
    final files = (await dir.list().toList()).whereType<File>().where((e) => e.path.endsWith('.json')).toList()
      ..sort((a, b) => b.path.compareTo(a.path));
    return files;
  }

  Future<void> autoIfDue(bool enabled) async {
    if (!enabled) return;
    final last = int.tryParse((await db.loadSettings())['last_auto_backup'] ?? '') ?? 0;
    if (DateTime.now().millisecondsSinceEpoch - last > 24 * 3600 * 1000) await writeAuto();
  }
}
