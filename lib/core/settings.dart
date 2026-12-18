import 'package:flutter/material.dart';

class AppSettings {
  const AppSettings(this.m);
  final Map<String, String> m;

  int _i(String k, int d) => int.tryParse(m[k] ?? '') ?? d;
  bool _b(String k, bool d) => m[k] == null ? d : m[k] == '1';

  ThemeMode get themeMode => switch (m['theme']) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
  String get userName => m['name'] ?? '';
  bool get askedName => _b('askedName', false);
  bool get notifEnabled => _b('notif', true);
  bool get notifClasses => _b('nClasses', true);
  bool get notifExams => _b('nExams', true);
  bool get notifTasks => _b('nTasks', true);
  bool get notifStudy => _b('nStudy', false);
  int get classLeadMin => _i('classLead', 15);
  int get dailyGoalMin => _i('goalMin', 120);
  int get studyRemindMin => _i('studyRemind', 20 * 60);
  int get focusMin => _i('focus', 25);
  int get shortBreakMin => _i('short', 5);
  int get longBreakMin => _i('long', 15);
  int get cycles => _i('cycles', 4);
  bool get autoBackup => _b('autoBackup', true);

  AppSettings put(String k, Object v) =>
      AppSettings({...m, k: v is bool ? (v ? '1' : '0') : '$v'});
}
