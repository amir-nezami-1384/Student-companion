import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../data/models.dart';
import '../features/courses/course_detail_page.dart';
import '../features/courses/course_form_page.dart';
import '../features/courses/courses_page.dart';
import '../features/exams/exam_form_page.dart';
import '../features/exams/exams_page.dart';
import '../features/gpa/gpa_page.dart';
import '../features/home/home_page.dart';
import '../features/notes/note_form_page.dart';
import '../features/notes/notes_page.dart';
import '../features/schedule/event_form_page.dart';
import '../features/schedule/schedule_page.dart';
import '../features/settings/backup_page.dart';
import '../features/settings/settings_page.dart';
import '../features/stats/stats_page.dart';
import '../features/study/study_page.dart';
import '../features/tasks/task_form_page.dart';
import '../features/tasks/tasks_page.dart';

final _rootKey = GlobalKey<NavigatorState>();

GoRoute _r(String path, Widget Function(BuildContext, GoRouterState) b) => GoRoute(path: path, parentNavigatorKey: _rootKey, builder: b);

final routerProvider = Provider<GoRouter>((ref) => GoRouter(
      navigatorKey: _rootKey,
      initialLocation: '/home',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (c, s, shell) => MainShell(shell: shell),
          branches: [
            StatefulShellBranch(routes: [GoRoute(path: '/home', builder: (c, s) => const HomePage())]),
            StatefulShellBranch(routes: [GoRoute(path: '/schedule', builder: (c, s) => const SchedulePage())]),
            StatefulShellBranch(routes: [GoRoute(path: '/courses', builder: (c, s) => const CoursesPage())]),
            StatefulShellBranch(routes: [GoRoute(path: '/stats', builder: (c, s) => const StatsPage())]),
            StatefulShellBranch(routes: [GoRoute(path: '/settings', builder: (c, s) => const SettingsPage())]),
          ],
        ),
        _r('/tasks', (c, s) => const TasksPage()),
        _r('/task-form', (c, s) => TaskFormPage(task: s.extra is Task ? s.extra as Task : null, courseId: int.tryParse(s.uri.queryParameters['course'] ?? ''), date: int.tryParse(s.uri.queryParameters['date'] ?? ''))),
        _r('/exams', (c, s) => const ExamsPage()),
        _r('/exam-form', (c, s) => ExamFormPage(exam: s.extra is Exam ? s.extra as Exam : null, date: int.tryParse(s.uri.queryParameters['date'] ?? ''))),
        _r('/event-form', (c, s) => EventFormPage(event: s.extra is AppEvent ? s.extra as AppEvent : null, date: int.tryParse(s.uri.queryParameters['date'] ?? ''))),
        _r('/gpa', (c, s) => const GpaPage()),
        _r('/study', (c, s) => const StudyPage()),
        _r('/notes', (c, s) => const NotesPage()),
        _r('/note-form', (c, s) => NoteFormPage(note: s.extra is Note ? s.extra as Note : null, courseId: int.tryParse(s.uri.queryParameters['course'] ?? ''))),
        _r('/course-form', (c, s) => CourseFormPage(course: s.extra is Course ? s.extra as Course : null)),
        _r('/course/:id', (c, s) => CourseDetailPage(courseId: int.parse(s.pathParameters['id']!))),
        _r('/backup', (c, s) => const BackupPage()),
      ],
    ));

class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.shell});
  final StatefulNavigationShell shell;
  @override
  Widget build(BuildContext context) => Scaffold(
        body: shell,
        bottomNavigationBar: NavigationBar(
          selectedIndex: shell.currentIndex,
          onDestinationSelected: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'خانه'),
            NavigationDestination(icon: Icon(Icons.calendar_month_outlined), selectedIcon: Icon(Icons.calendar_month_rounded), label: 'برنامه'),
            NavigationDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book_rounded), label: 'دروس'),
            NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart_rounded), label: 'آمار'),
            NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings_rounded), label: 'تنظیمات'),
          ],
        ),
      );
}
