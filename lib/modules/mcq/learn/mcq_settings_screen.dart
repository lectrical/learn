import 'package:bank_format/bank_format.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:io';

import '../../../core/app_theme.dart';
import '../../../core/clock.dart';
import '../../../core/error_log.dart';
import '../../../core/layout.dart';
import '../../../core/settings.dart';
import '../../../core/widgets/area_box.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/dialogs.dart';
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
    return AppPage(
      title: 'Settings',
      body: ListenableBuilder(
        listenable: settings,
        builder: (context, _) => ListView(
          padding: pagePadding(context, maxWidth: formWidth),
          children: [
            ShadeBox(
              title: 'Look and feel',
              children: [
                const ThemePicker(),
                const SizedBox(height: 16),
                TapRow(
                  child: FSwitch(
                    label: const Text('Vibrate on answer'),
                    semanticsLabel: 'Vibrate on answer',
                    value: settings.haptics,
                    onChange: settings.setHaptics,
                  ),
                ),
              ],
            ),
            ShadeBox(
              title: 'Banks shown',
              deep: true,
              children: [
                FTileGroup(
                  description: const Text('Hidden banks stay downloaded but are left off the home screen.'),
                  children: [
                    for (final b in banks)
                      FTile(
                        prefix: ColourDot(colour: bankColour(b.meta.colour)),
                        title: Text(b.meta.title),
                        suffix: settings.hiddenBankIds.contains(b.meta.id)
                            ? const Text('Hidden')
                            : const Icon(FLucideIcons.check),
                        selected: !settings.hiddenBankIds.contains(b.meta.id),
                        semanticsLabel: b.meta.title,
                        onPress: () {
                          final hidden = {...settings.hiddenBankIds};
                          hidden.contains(b.meta.id) ? hidden.remove(b.meta.id) : hidden.add(b.meta.id);
                          settings.setHiddenBankIds(hidden);
                        },
                      ),
                  ],
                ),
                const BankSourceSettings(),
              ],
            ),
            ShadeBox(
              title: 'Progress backup',
              children: [
                FTileGroup(
                  children: [
                    FTile(
                      prefix: const Icon(FLucideIcons.upload),
                      title: const Text('Export progress'),
                      subtitle: const Text('Save your scores and history to a file'),
                      onPress: () => _export(context, ref),
                    ),
                    FTile(
                      prefix: const Icon(FLucideIcons.download),
                      title: const Text('Import progress'),
                      subtitle: const Text('Replace this device’s scores and history from a file'),
                      onPress: () => _import(context, ref),
                    ),
                  ],
                ),
              ],
            ),
            ShadeBox(
              title: 'Problems',
              deep: true,
              children: [
                FTileGroup(
                  children: [
                    FTile(
                      prefix: const Icon(FLucideIcons.messageSquareWarning),
                      title: const Text('Reported problems'),
                      suffix: const Icon(FLucideIcons.chevronRight),
                      onPress: () => context.push('/mcq/reports'),
                    ),
                    FTile(
                      prefix: const Icon(FLucideIcons.bug),
                      title: const Text('Error log'),
                      subtitle: const Text('Errors recorded on this device'),
                      suffix: ListenableBuilder(
                        listenable: ref.watch(errorLogProvider),
                        builder: (context, _) {
                          final n = ref.read(errorLogProvider).newCount;
                          return n > 0 ? Text('$n new') : const Icon(FLucideIcons.chevronRight);
                        },
                      ),
                      onPress: () => context.push('/error-log'),
                    ),
                  ],
                ),
              ],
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
    final ok = await confirmDialog(
      context,
      title: 'Import progress?',
      body: 'This replaces all your scores and history on this device. Continue?',
      confirm: 'Replace',
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    try {
      await _backup(ref).import(File(path));
      ref.invalidate(openSessionProvider);
      ref.invalidate(answerLogProvider);
      if (context.mounted) showToast(context, 'Progress restored');
    } on BackupFormatException catch (e) {
      if (context.mounted) showToast(context, e.message);
    }
  }
}

/// The "Report a problem" notes sent from this device.
class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reports = ref.watch(_reportsProvider).value ?? const <Report>[];
    final c = context.colours;
    return AppPage(
      title: 'Reported problems',
      body: reports.isEmpty
          ? Center(child: Text('No reports yet.', style: TextStyle(color: c.mutedText)))
          : ListView(padding: pagePadding(context), children: [
              FTileGroup(
                children: [
                  for (final r in reports)
                    FTile(
                      prefix: const Icon(FLucideIcons.messageSquareWarning),
                      title: Text(r.note),
                      subtitle: Text('${r.bankId} · ${r.questionId}'),
                    ),
                ],
              ),
            ]),
    );
  }
}
