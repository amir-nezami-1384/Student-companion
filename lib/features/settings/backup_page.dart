import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/backup/backup_service.dart';
import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/fa.dart';
import '../../core/widgets/common.dart';

class BackupPage extends ConsumerStatefulWidget {
  const BackupPage({super.key});
  @override
  ConsumerState<BackupPage> createState() => _S();
}

class _S extends ConsumerState<BackupPage> {
  bool busy = false;
  List<File> local = [];

  BackupService get svc => BackupService(ref.read(dbProvider));

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final l = await svc.listLocal();
    if (mounted) setState(() => local = l);
  }

  Future<void> _run(Future<void> Function() f) async {
    setState(() => busy = true);
    try { await f(); } catch (e) { if (mounted) showMsg(context, 'عملیات ناموفق بود: $e', error: true); }
    if (mounted) setState(() => busy = false);
    _load();
  }

  Future<void> _export() => _run(() async {
        final json = await svc.toJson();
        final bytes = Uint8List.fromList(utf8.encode(json));
        final path = await FilePicker.platform.saveFile(dialogTitle: 'ذخیره فایل پشتیبان', fileName: svc.suggestedName(), bytes: bytes);
        if (path == null) { if (mounted) showMsg(context, 'ذخیره‌سازی لغو شد'); return; }
        await ref.read(dbProvider).addBackupMeta('manual', path, bytes.length, true, 'موفق');
        if (mounted) showMsg(context, 'فایل پشتیبان با موفقیت ذخیره شد');
      });

  Future<void> _share() => _run(() async {
        final json = await svc.toJson();
        final dir = await getTemporaryDirectory();
        final f = File(p.join(dir.path, svc.suggestedName()));
        await f.writeAsString(json, flush: true);
        await Share.shareXFiles([XFile(f.path)], subject: 'پشتیبان همراه دانشجو');
      });

  Future<void> _backupNow() => _run(() async {
        final f = await svc.writeAuto();
        if (mounted) showMsg(context, f == null ? 'ساخت نسخه پشتیبان ناموفق بود' : 'نسخه پشتیبان ساخته شد', error: f == null);
      });

  Future<void> _restoreFromFile() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.any, withData: true);
    if (r == null || r.files.isEmpty) return;
    final pf = r.files.single;
    String text;
    try {
      text = utf8.decode(pf.bytes ?? await File(pf.path!).readAsBytes());
    } catch (_) {
      if (mounted) showMsg(context, 'فایل قابل خواندن نیست. اطلاعات فعلی تغییری نکرد.', error: true);
      return;
    }
    await _confirmRestore(text);
  }

  Future<void> _confirmRestore(String text) async {
    final check = BackupService.validate(text);
    if (!mounted) return;
    if (!check.ok) {
      showDialog(context: context, builder: (c) => AlertDialog(title: const Text('فایل نامعتبر'), content: Text('${check.error}\n\nاطلاعات فعلی شما دست‌نخورده باقی ماند.'), actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('باشه'))]));
      return;
    }
    final n = check.counts;
    final ok = await confirmDialog(
      context, 'بازیابی اطلاعات',
      'فایل معتبر است${check.createdAt == null ? '' : ' (ساخته‌شده در ${jDateTime(check.createdAt!)})'}.\n'
      '${fa(n['courses'])} درس، ${fa(n['tasks'])} تکلیف، ${fa(n['exams'])} امتحان، ${fa(n['notes'])} یادداشت، ${fa(n['study_sessions'])} جلسه مطالعه، ${fa(n['semesters'])} ترم.\n\n'
      'با بازیابی، اطلاعات فعلی جایگزین می‌شود (قبلش یک نسخه ایمنی ساخته می‌شود). ادامه می‌دهید؟',
      confirm: 'بازیابی', danger: true,
    );
    if (!ok) return;
    await _run(() async {
      await svc.writeAuto(prefix: 'pre_restore');
      try {
        await svc.restore(text);
      } catch (e) {
        if (mounted) showMsg(context, 'بازیابی ناموفق بود و اطلاعات فعلی حفظ شد: $e', error: true);
        return;
      }
      await ref.read(settingsProvider.notifier).reload();
      await ref.read(changesProvider)();
      if (mounted) showMsg(context, 'بازیابی با موفقیت انجام شد');
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('پشتیبان‌گیری و بازیابی')),
      body: Stack(children: [
        ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 32), children: [
          AppCard(
            color: tint(AppColors.yellow, context.dark ? 0.2 : 0.22),
            child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.warning_amber_rounded, color: AppColors.yellow),
              SizedBox(width: 10),
              Expanded(child: Text('«همراه دانشجو» کاملاً آفلاین است و اطلاعات فقط روی همین گوشی ذخیره می‌شود. با حذف برنامه ممکن است اطلاعات فضای خصوصی آن (از جمله پشتیبان‌های خودکار) پاک شود. برای نگهداری بلندمدت یا انتقال به گوشی دیگر حتماً یک نسخه پشتیبان دستی در جای امن (حافظه گوشی، فلش یا پیام‌رسان) نگه دارید.')),
            ]),
          ),
          const SectionTitle('پشتیبان‌گیری'),
          AppCard(padding: EdgeInsets.zero, child: Column(children: [
            ListTile(leading: const Icon(Icons.save_alt_rounded), title: const Text('ذخیره فایل پشتیبان در مکان دلخواه'), subtitle: const Text('انتخاب پوشه و نام فایل'), onTap: busy ? null : _export),
            ListTile(leading: const Icon(Icons.ios_share_rounded), title: const Text('ارسال / انتقال فایل پشتیبان'), subtitle: const Text('ارسال با پیام‌رسان یا ذخیره در فضای ابری برای گوشی دیگر'), onTap: busy ? null : _share),
            ListTile(leading: const Icon(Icons.history_rounded), title: const Text('ساخت پشتیبان محلی همین حالا'), subtitle: const Text('در فضای خصوصی برنامه'), onTap: busy ? null : _backupNow),
            SwitchListTile(secondary: const Icon(Icons.autorenew_rounded), title: const Text('پشتیبان خودکار روزانه'), subtitle: const Text('۷ نسخه آخر نگه داشته می‌شود'), value: s.autoBackup, onChanged: (v) => ref.read(settingsProvider.notifier).put('autoBackup', v)),
          ])),
          const SectionTitle('بازیابی'),
          AppCard(padding: EdgeInsets.zero, child: ListTile(leading: const Icon(Icons.restore_rounded), title: const Text('بازیابی از فایل پشتیبان'), subtitle: const Text('فایل قبل از بازیابی بررسی می‌شود'), onTap: busy ? null : _restoreFromFile)),
          const SectionTitle('پشتیبان‌های محلی برنامه'),
          if (local.isEmpty) Text('هنوز نسخه‌ای ساخته نشده است.', style: TextStyle(color: context.muted)),
          for (final f in local)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Row(children: [
                  const Icon(Icons.description_rounded),
                  const SizedBox(width: 10),
                  Expanded(child: Text(p.basename(f.path), style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis)),
                  TextButton(onPressed: busy ? null : () async => _confirmRestore(await f.readAsString()), child: const Text('بازیابی')),
                ]),
              ),
            ),
        ]),
        if (busy) const Positioned.fill(child: ColoredBox(color: Color(0x55000000), child: Center(child: CircularProgressIndicator()))),
      ]),
    );
  }
}
