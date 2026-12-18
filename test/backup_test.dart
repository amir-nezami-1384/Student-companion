import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_companion/core/backup/backup_service.dart';

Map<String, Object?> sample() => {
      'format': BackupService.format,
      'version': 1,
      'created_at': 1700000000000,
      'tables': {
        'semesters': [{'id': 1, 'title': 'ترم ۱', 'is_current': 1}],
        'courses': [{'id': 1, 'name': 'ریاضی', 'credits': 3, 'color': 4285000000, 'semester_id': 1}],
        'course_schedules': [{'id': 1, 'course_id': 1, 'weekday': 0, 'start_min': 480, 'end_min': 600}],
        'tasks': [{'id': 1, 'course_id': 1, 'title': 'تمرین', 'due_at': 1700000000000, 'priority': 1, 'status': 0}],
        'exams': [{'id': 1, 'course_id': 1, 'title': 'میان‌ترم', 'exam_at': 1700000000000}],
        'events': [],
        'grades': [{'id': 1, 'semester_id': 1, 'course_id': 1, 'title': 'ریاضی', 'credits': 3, 'score': 18}],
        'study_sessions': [{'id': 1, 'course_id': null, 'started_at': 1, 'ended_at': 2, 'duration_sec': 60}],
        'notes': [{'id': 1, 'title': 'n', 'body': 'b', 'created_at': 1, 'updated_at': 1}],
        'user_settings': [{'key': 'theme', 'value': 'dark'}],
      },
    };

BackupCheck check(Map<String, Object?> m) => BackupService.validate(jsonEncode(m));

void main() {
  test('فایل معتبر پذیرفته می‌شود', () {
    final c = check(sample());
    expect(c.ok, isTrue, reason: c.error);
    expect(c.counts['courses'], 1);
  });
  test('متن نامعتبر', () => expect(BackupService.validate('این json نیست').ok, isFalse));
  test('فرمت اشتباه', () => expect(check({...sample(), 'format': 'other'}).ok, isFalse));
  test('نسخه جدیدتر از برنامه', () => expect(check({...sample(), 'version': 99}).ok, isFalse));
  test('جدول گم‌شده', () {
    final m = sample();
    (m['tables'] as Map).remove('notes');
    expect(check(m).ok, isFalse);
  });
  test('ارجاع به درسِ ناموجود', () {
    final m = sample();
    ((m['tables'] as Map)['tasks'] as List)[0]['course_id'] = 99;
    expect(check(m).ok, isFalse);
  });
  test('شناسه تکراری', () {
    final m = sample();
    ((m['tables'] as Map)['courses'] as List).add({'id': 1, 'name': 'x', 'credits': 1, 'color': 1});
    expect(check(m).ok, isFalse);
  });
  test('نمره نامعتبر', () {
    final m = sample();
    ((m['tables'] as Map)['grades'] as List)[0]['score'] = 25;
    expect(check(m).ok, isFalse);
  });
}
