import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/backup/backup_service.dart';
import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/fa.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_widgets.dart';
import '../../core/widgets/logo.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});
  @override
  ConsumerState<SettingsPage> createState() => _S();
}

class _S extends ConsumerState<SettingsPage> {
  bool? permitted;

  @override
  void initState() {
    super.initState();
    _checkPerm();
  }

  Future<void> _checkPerm() async {
    final p = await ref.read(notifProvider).isPermitted();
    if (mounted) setState(() => permitted = p);
  }

  Future<void> _set(String k, Object v, {bool resched = false}) async {
    await ref.read(settingsProvider.notifier).put(k, v);
    if (resched) await ref.read(changesProvider)();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('تنظیمات')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 32), children: [
        const SectionTitle('ظاهر'),
        AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('تم برنامه', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(value: ThemeMode.light, label: Text('روشن'), icon: Icon(Icons.light_mode_rounded)),
                ButtonSegment(value: ThemeMode.dark, label: Text('تاریک'), icon: Icon(Icons.dark_mode_rounded)),
                ButtonSegment(value: ThemeMode.system, label: Text('خودکار'), icon: Icon(Icons.brightness_auto_rounded)),
              ],
              selected: {s.themeMode},
              onSelectionChanged: (v) => _set('theme', switch (v.first) { ThemeMode.light => 'light', ThemeMode.dark => 'dark', _ => 'system' }),
            ),
          ),
          const SizedBox(height: 4),
          ListTile(contentPadding: EdgeInsets.zero, title: const Text('نام شما'), subtitle: Text(s.userName.isEmpty ? 'تنظیم نشده' : s.userName), trailing: const Icon(Icons.edit_rounded), onTap: () => _name(context, s.userName)),
        ])),
        const SectionTitle('اعلان‌ها'),
        AppCard(padding: const EdgeInsets.symmetric(vertical: 4), child: Column(children: [
          SwitchListTile(
            title: const Text('فعال‌سازی اعلان‌ها'),
            subtitle: Text(permitted == false ? 'مجوز اعلان در گوشی داده نشده است' : 'یادآوری‌ها کاملاً آفلاین هستند'),
            value: s.notifEnabled,
            onChanged: (v) async {
              await _set('notif', v, resched: true);
              if (v) { final ok = await ref.read(notifProvider).requestPermission(); await _checkPerm(); if (!ok && mounted) showMsg(context, 'برای دریافت اعلان، مجوز را در تنظیمات گوشی (اعلان‌ها) فعال کنید.', error: true); }
            },
          ),
          if (permitted == false) ListTile(leading: const Icon(Icons.warning_amber_rounded, color: AppColors.yellow), title: const Text('درخواست مجوز اعلان'), onTap: () async { await ref.read(notifProvider).requestPermission(); _checkPerm(); }),
          SwitchListTile(title: const Text('کلاس‌ها'), value: s.notifClasses, onChanged: s.notifEnabled ? (v) => _set('nClasses', v, resched: true) : null),
          SwitchListTile(title: const Text('امتحانات'), value: s.notifExams, onChanged: s.notifEnabled ? (v) => _set('nExams', v, resched: true) : null),
          SwitchListTile(title: const Text('تکالیف و رویدادها'), value: s.notifTasks, onChanged: s.notifEnabled ? (v) => _set('nTasks', v, resched: true) : null),
          SwitchListTile(title: const Text('یادآور روزانه مطالعه'), value: s.notifStudy, onChanged: s.notifEnabled ? (v) => _set('nStudy', v, resched: true) : null),
          if (s.notifStudy && s.notifEnabled)
            ListTile(
              title: const Text('ساعت یادآور مطالعه'),
              trailing: Text(minToHm(s.studyRemindMin), style: const TextStyle(fontWeight: FontWeight.w800)),
              onTap: () async {
                final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: s.studyRemindMin ~/ 60, minute: s.studyRemindMin % 60));
                if (t != null) _set('studyRemind', t.hour * 60 + t.minute, resched: true);
              },
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: DropdownField<int>(label: 'یادآوری کلاس چند دقیقه قبل از شروع', value: [5, 10, 15, 30, 60].contains(s.classLeadMin) ? s.classLeadMin : 15, items: {for (final m in [5, 10, 15, 30, 60]) m: '${fa(m)} دقیقه'}, onChanged: (v) => _set('classLead', v, resched: true)),
          ),
        ])),
        const SectionTitle('مطالعه'),
        AppCard(child: Column(children: [
          Row(children: [
            const Expanded(child: Text('هدف مطالعه روزانه', style: TextStyle(fontWeight: FontWeight.w700))),
            Text(durationText(s.dailyGoalMin * 60), style: const TextStyle(fontWeight: FontWeight.w800)),
          ]),
          Slider(value: s.dailyGoalMin.clamp(15, 600).toDouble(), min: 15, max: 600, divisions: 39, label: durationText(s.dailyGoalMin * 60), onChanged: (v) => ref.read(settingsProvider.notifier).put('goalMin', v.round()), onChangeEnd: (_) => ref.read(changesProvider)()),
          ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.timelapse_rounded), title: const Text('زمان‌های پومودورو'), subtitle: Text('تمرکز ${fa(s.focusMin)} • استراحت ${fa(s.shortBreakMin)} • استراحت بلند ${fa(s.longBreakMin)} دقیقه'), trailing: const Icon(Icons.chevron_left_rounded), onTap: () => context.push('/study')),
        ])),
        const SectionTitle('داده‌ها'),
        AppCard(padding: EdgeInsets.zero, child: Column(children: [
          ListTile(leading: const Icon(Icons.backup_rounded), title: const Text('پشتیبان‌گیری و بازیابی'), subtitle: const Text('خروجی گرفتن، انتقال به گوشی دیگر و بازیابی'), trailing: const Icon(Icons.chevron_left_rounded), onTap: () => context.push('/backup')),
          ListTile(
            leading: const Icon(Icons.delete_forever_rounded, color: Colors.redAccent),
            title: const Text('حذف همه اطلاعات', style: TextStyle(color: Colors.redAccent)),
            subtitle: const Text('قبل از حذف یک نسخه ایمنی ساخته می‌شود'),
            onTap: () => _wipe(context),
          ),
        ])),
        const SectionTitle('درباره'),
        AppCard(
          onTap: () => _about(context),
          child: Row(children: [
            const AppLogo(size: 48),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('همراه دانشجو', style: TextStyle(fontWeight: FontWeight.w800)),
              Text('نسخه ${fa('1.0.0')}', style: TextStyle(color: context.muted, fontSize: 12)),
            ])),
            const Icon(Icons.info_outline_rounded),
          ]),
        ),
      ]),
    );
  }

  Future<void> _name(BuildContext context, String cur) async {
    final ctrl = TextEditingController(text: cur);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('نام شما'),
        content: TextField(controller: ctrl, decoration: inputDeco(c, 'نام')),
        actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('انصراف')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('ذخیره'))],
      ),
    );
    if (ok == true) await _set('name', ctrl.text.trim());
  }

  Future<void> _wipe(BuildContext context) async {
    if (!await confirmDialog(context, 'حذف همه اطلاعات', 'همه دروس، تکالیف، امتحانات، نمرات، یادداشت‌ها و جلسات مطالعه پاک می‌شود. ادامه می‌دهید؟', confirm: 'ادامه', danger: true)) return;
    if (!context.mounted) return;
    if (!await confirmDialog(context, 'تأیید نهایی', 'این کار قابل بازگشت نیست (مگر با فایل پشتیبان). واقعاً حذف شود؟', confirm: 'بله، حذف شود', danger: true)) return;
    final bs = BackupServiceRef.of(ref);
    await bs.writeAuto(prefix: 'pre_wipe');
    await ref.read(dbProvider).wipeAll();
    await ref.read(changesProvider)();
    if (context.mounted) showMsg(context, 'همه اطلاعات حذف شد. یک نسخه ایمنی در پشتیبان‌ها نگه داشته شد.');
  }

  void _about(BuildContext context) => showDialog(
        context: context,
        builder: (c) => AlertDialog(
          title: const Row(children: [AppLogo(size: 36), SizedBox(width: 10), Text('همراه دانشجو')]),
          content: const Text('Student Companion • نسخه ۱٫۰٫۰\n\nدستیار جامع دانشجویی برای مدیریت دروس، برنامه، تکالیف، امتحانات، معدل، مطالعه و یادداشت‌ها.\n\nتمام اطلاعات فقط روی همین گوشی ذخیره می‌شود و برنامه به اینترنت نیاز ندارد.\n\n«مسیر موفقیت تحصیلی تو»'),
          actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('بستن'))],
        ),
      );
}

class BackupServiceRef {
  static BackupService of(WidgetRef ref) => BackupService(ref.read(dbProvider));
}
