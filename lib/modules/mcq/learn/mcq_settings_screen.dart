import 'package:bank_format/bank_format.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:io';

import '../../../core/clock.dart';
import '../../../core/layout.dart';
import '../../../core/settings.dart';
import '../data/bank_store.dart';
import '../data/progress_backup.dart';
import '../data/progress_db.dart';
import '../data/session_repository.dart';
import 'bank_source_settings.dart';
import 'theme_picker.dart';
import 'mcq_providers.dart';

final _reportsProvider = StreamProvider.autoDispose<List<Report>>(
  (ref) => ref.watch(sessionRepositoryProvider).watchReports(),
);

/// Settings for multiple choice: look and feel, which banks show, where banks
/// come from, and progress backup.
class McqSettingsScreen extends ConsumerWidget {
  const McqSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final banks = ref.watch(banksProvider).value ?? const <Bank>[];
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListenableBuilder(
        listenable: settings,
        builder: (context, _) => ListView(
          padding: pagePadding(context, maxWidth: formWidth),
          children: [
            const SectionHeading('Look and feel', first: true),
            const ThemePicker(),
            const SizedBox(height: 16),
            SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(value: ThemeMode.system, label: Text('System')),
                ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
              ],
              selected: {settings.themeMode},
              showSelectedIcon: false,
              onSelectionChanged: (v) => settings.setThemeMode(v.first),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Vibrate on answer'),
              value: settings.haptics,
              onChanged: settings.setHaptics,
            ),
            const SectionHeading('Banks shown'),
            Card(
              child: Column(children: [
                for (final b in banks)
                  CheckboxListTile(
                    title: Text(b.meta.title),
                    value: !settings.hiddenBankIds.contains(b.meta.id),
                    onChanged: (show) {
                      final hidden = {...settings.hiddenBankIds};
                      show == true ? hidden.remove(b.meta.id) : hidden.add(b.meta.id);
                      settings.setHiddenBankIds(hidden);
                    },
                  ),
              ]),
            ),
            const BankSourceSettings(),
            const SectionHeading('Progress backup'),
            Card(
              child: Column(children: [
                ListTile(
                  leading: const Icon(Icons.upload_file),
                  title: const Text('Export progress'),
                  subtitle: const Text('Save your scores and history to a file'),
                  onTap: () => _export(context, ref),
                ),
                const Divider(indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.download),
                  title: const Text('Import progress'),
                  subtitle: const Text('Replace this device’s scores and history from a file'),
                  onTap: () => _import(context, ref),
                ),
                const Divider(indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.report_outlined),
                  title: const Text('Reported problems'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/mcq/reports'),
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  ProgressBackup _backup(WidgetRef ref) =>
      ProgressBackup(ref.read(progressDbProvider), ref.read(clockProvider), tempDir: getTemporaryDirectory);

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    final file = await _backup(ref).export();
    await SharePlus.instance.share(ShareParams(files: [XFile(file.path)], subject: 'Lectrical Learn progress'));
  }

  Future<void> _import(BuildContext context, WidgetRef ref) async {
    final picked = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['zip']);
    final path = picked?.path;
    if (path == null || !context.mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Import progress?'),
        content: const Text('This replaces all your scores and history on this device. Continue?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Replace')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _backup(ref).import(File(path));
      ref.invalidate(openSessionProvider);
      ref.invalidate(bankStatsProvider);
      messenger.showSnackBar(const SnackBar(content: Text('Progress restored')));
    } on BackupFormatException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }
}

/// The "Report a problem" notes sent from this device.
class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reports = ref.watch(_reportsProvider).value ?? const <Report>[];
    return Scaffold(
      appBar: AppBar(title: const Text('Reported problems')),
      body: reports.isEmpty
          ? const Center(child: Text('No reports yet.'))
          : ListView(padding: pagePadding(context), children: [
              for (final r in reports)
                ListTile(
                  leading: const Icon(Icons.report_outlined),
                  title: Text(r.note),
                  subtitle: Text('${r.bankId} · ${r.questionId}'),
                ),
            ]),
    );
  }
}
