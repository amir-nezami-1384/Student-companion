import 'package:flutter/material.dart';
import '../core/utils/fa.dart';
import 'models.dart';

enum CalKind { cls, exam, task, event }

class CalItem {
  const CalItem({required this.kind, required this.title, required this.subtitle, required this.start, required this.end, required this.color, required this.ref, this.course});
  final CalKind kind;
  final String title, subtitle;
  final DateTime start, end;
  final Color color;
  final Object ref;
  final Course? course;
}

String kindLabel(CalKind k) => switch (k) {
      CalKind.cls => 'کلاس',
      CalKind.exam => 'امتحان',
      CalKind.task => 'تکلیف',
      CalKind.event => 'رویداد',
    };

class CalendarData {
  CalendarData({required this.courses, required this.slots, required this.tasks, required this.exams, required this.events});
  final List<Course> courses;
  final List<CourseSlot> slots;
  final List<Task> tasks;
  final List<Exam> exams;
  final List<AppEvent> events;

  Map<int, Course> get courseMap => {for (final c in courses) c.id!: c};

  List<CalItem> itemsOn(DateTime day) {
    final d = dateOnly(day);
    final cm = courseMap;
    final w = weekdayIndex(d);
    final out = <CalItem>[];
    for (final s in slots) {
      final c = cm[s.courseId];
      if (s.weekday != w || c == null) continue;
      out.add(CalItem(
        kind: CalKind.cls,
        title: c.name,
        subtitle: [c.teacher, s.location].where((e) => e.isNotEmpty).join(' • '),
        start: DateTime(d.year, d.month, d.day, 0, s.startMin),
        end: DateTime(d.year, d.month, d.day, 0, s.endMin),
        color: Color(c.color),
        ref: s,
        course: c,
      ));
    }
    for (final e in exams) {
      if (!sameDayD(e.examAt, d)) continue;
      final c = cm[e.courseId];
      out.add(CalItem(kind: CalKind.exam, title: e.title, subtitle: [c?.name ?? '', e.location].where((x) => x.isNotEmpty).join(' • '), start: e.examAt, end: e.endAt, color: const Color(0xFFF18BA5), ref: e, course: c));
    }
    for (final t in tasks) {
      if (!sameDayD(t.dueAt, d)) continue;
      final c = t.courseId == null ? null : cm[t.courseId];
      out.add(CalItem(kind: CalKind.task, title: t.title, subtitle: c?.name ?? '', start: t.dueAt, end: t.dueAt, color: const Color(0xFFF3B94F), ref: t, course: c));
    }
    for (final ev in events) {
      if (!sameDayD(ev.startAt, d)) continue;
      out.add(CalItem(kind: CalKind.event, title: ev.title, subtitle: ev.description, start: ev.startAt, end: ev.endAt, color: Color(ev.color), ref: ev));
    }
    out.sort((a, b) => a.start.compareTo(b.start));
    return out;
  }

  /// کلاس در حال برگزاری یا کلاس بعدی (تا ۷ روز آینده).
  CalItem? nextClass(DateTime now) {
    for (var i = 0; i < 8; i++) {
      final day = DateTime(now.year, now.month, now.day + i);
      for (final it in itemsOn(day).where((e) => e.kind == CalKind.cls)) {
        if (it.end.isAfter(now)) return it;
      }
    }
    return null;
  }
}

bool sameDayD(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
