int _i(Object? v) => (v as num).toInt();
int? _ni(Object? v) => v == null ? null : (v as num).toInt();
double _d(Object? v) => (v as num).toDouble();
DateTime _dt(Object? v) => DateTime.fromMillisecondsSinceEpoch(_i(v));
DateTime? _ndt(Object? v) => v == null ? null : _dt(v);
int msOf(DateTime d) => d.millisecondsSinceEpoch;

typedef DbRow = Map<String, Object?>;

class Semester {
  const Semester({this.id, required this.title, this.isCurrent = false});
  final int? id;
  final String title;
  final bool isCurrent;
  factory Semester.fromMap(DbRow m) =>
      Semester(id: _i(m['id']), title: m['title'] as String, isCurrent: _i(m['is_current']) == 1);
  DbRow toMap() => {'title': title, 'is_current': isCurrent ? 1 : 0};
}

class Course {
  const Course({this.id, required this.name, this.teacher = '', required this.credits, required this.color, this.description = '', this.semesterId});
  final int? id;
  final String name, teacher, description;
  final double credits;
  final int color;
  final int? semesterId;
  factory Course.fromMap(DbRow m) => Course(
        id: _i(m['id']),
        name: m['name'] as String,
        teacher: m['teacher'] as String,
        credits: _d(m['credits']),
        color: _i(m['color']),
        description: m['description'] as String,
        semesterId: _ni(m['semester_id']),
      );
  DbRow toMap() => {'name': name, 'teacher': teacher, 'credits': credits, 'color': color, 'description': description, 'semester_id': semesterId};
}

class CourseSlot {
  const CourseSlot({this.id, required this.courseId, required this.weekday, required this.startMin, required this.endMin, this.location = ''});
  final int? id;
  final int courseId, weekday, startMin, endMin;
  final String location;
  factory CourseSlot.fromMap(DbRow m) => CourseSlot(
        id: _i(m['id']),
        courseId: _i(m['course_id']),
        weekday: _i(m['weekday']),
        startMin: _i(m['start_min']),
        endMin: _i(m['end_min']),
        location: m['location'] as String,
      );
  DbRow toMap() => {'course_id': courseId, 'weekday': weekday, 'start_min': startMin, 'end_min': endMin, 'location': location};
}

class Task {
  const Task({this.id, this.courseId, required this.title, this.description = '', required this.dueAt, this.priority = 1, this.status = 0, this.completedAt, this.reminderMin});
  final int? id;
  final int? courseId;
  final String title, description;
  final DateTime dueAt;
  final int priority; // 0 کم، 1 متوسط، 2 زیاد
  final int status; // 0 انجام‌نشده، 1 در حال انجام، 2 انجام‌شده
  final DateTime? completedAt;
  final int? reminderMin;
  bool get done => status == 2;
  bool get overdue => !done && dueAt.isBefore(DateTime.now());
  factory Task.fromMap(DbRow m) => Task(
        id: _i(m['id']),
        courseId: _ni(m['course_id']),
        title: m['title'] as String,
        description: m['description'] as String,
        dueAt: _dt(m['due_at']),
        priority: _i(m['priority']),
        status: _i(m['status']),
        completedAt: _ndt(m['completed_at']),
        reminderMin: _ni(m['reminder_min']),
      );
  DbRow toMap() => {
        'course_id': courseId,
        'title': title,
        'description': description,
        'due_at': msOf(dueAt),
        'priority': priority,
        'status': status,
        'completed_at': completedAt == null ? null : msOf(completedAt!),
        'reminder_min': reminderMin,
      };
}

class Exam {
  const Exam({this.id, required this.courseId, required this.title, required this.examAt, this.durationMin = 90, this.location = '', this.description = '', this.reminderMin});
  final int? id;
  final int courseId, durationMin;
  final String title, location, description;
  final DateTime examAt;
  final int? reminderMin;
  DateTime get endAt => examAt.add(Duration(minutes: durationMin));
  factory Exam.fromMap(DbRow m) => Exam(
        id: _i(m['id']),
        courseId: _i(m['course_id']),
        title: m['title'] as String,
        examAt: _dt(m['exam_at']),
        durationMin: _i(m['duration_min']),
        location: m['location'] as String,
        description: m['description'] as String,
        reminderMin: _ni(m['reminder_min']),
      );
  DbRow toMap() => {'course_id': courseId, 'title': title, 'exam_at': msOf(examAt), 'duration_min': durationMin, 'location': location, 'description': description, 'reminder_min': reminderMin};
}

class AppEvent {
  const AppEvent({this.id, required this.title, this.description = '', required this.startAt, required this.endAt, required this.color, this.reminderMin});
  final int? id;
  final String title, description;
  final DateTime startAt, endAt;
  final int color;
  final int? reminderMin;
  factory AppEvent.fromMap(DbRow m) => AppEvent(
        id: _i(m['id']),
        title: m['title'] as String,
        description: m['description'] as String,
        startAt: _dt(m['start_at']),
        endAt: _dt(m['end_at']),
        color: _i(m['color']),
        reminderMin: _ni(m['reminder_min']),
      );
  DbRow toMap() => {'title': title, 'description': description, 'start_at': msOf(startAt), 'end_at': msOf(endAt), 'color': color, 'reminder_min': reminderMin};
}

class GradeEntry {
  const GradeEntry({this.id, required this.semesterId, this.courseId, required this.title, required this.credits, required this.score, this.provisional = false});
  final int? id;
  final int semesterId;
  final int? courseId;
  final String title;
  final double credits, score;
  final bool provisional;
  factory GradeEntry.fromMap(DbRow m) => GradeEntry(
        id: _i(m['id']),
        semesterId: _i(m['semester_id']),
        courseId: _ni(m['course_id']),
        title: m['title'] as String,
        credits: _d(m['credits']),
        score: _d(m['score']),
        provisional: _i(m['provisional']) == 1,
      );
  DbRow toMap() => {'semester_id': semesterId, 'course_id': courseId, 'title': title, 'credits': credits, 'score': score, 'provisional': provisional ? 1 : 0};
}

class StudySession {
  const StudySession({this.id, this.courseId, required this.startedAt, required this.endedAt, required this.durationSec, this.kind = 'free', this.pomodoros = 0});
  final int? id;
  final int? courseId;
  final DateTime startedAt, endedAt;
  final int durationSec, pomodoros;
  final String kind; // free | pomodoro
  factory StudySession.fromMap(DbRow m) => StudySession(
        id: _i(m['id']),
        courseId: _ni(m['course_id']),
        startedAt: _dt(m['started_at']),
        endedAt: _dt(m['ended_at']),
        durationSec: _i(m['duration_sec']),
        kind: m['kind'] as String,
        pomodoros: _i(m['pomodoros']),
      );
  DbRow toMap() => {'course_id': courseId, 'started_at': msOf(startedAt), 'ended_at': msOf(endedAt), 'duration_sec': durationSec, 'kind': kind, 'pomodoros': pomodoros};
}

class Note {
  const Note({this.id, required this.title, required this.body, this.courseId, this.category = '', required this.createdAt, required this.updatedAt});
  final int? id;
  final String title, body, category;
  final int? courseId;
  final DateTime createdAt, updatedAt;
  factory Note.fromMap(DbRow m) => Note(
        id: _i(m['id']),
        title: m['title'] as String,
        body: m['body'] as String,
        courseId: _ni(m['course_id']),
        category: m['category'] as String,
        createdAt: _dt(m['created_at']),
        updatedAt: _dt(m['updated_at']),
      );
  DbRow toMap() => {'title': title, 'body': body, 'course_id': courseId, 'category': category, 'created_at': msOf(createdAt), 'updated_at': msOf(updatedAt)};
}
