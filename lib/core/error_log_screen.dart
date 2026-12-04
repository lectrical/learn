import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'app_theme.dart';
import 'error_log.dart';
import 'layout.dart';
import 'palette.dart';
import 'widgets/app_page.dart';
import 'widgets/dialogs.dart';

/// Errors the app didn't handle, newest first, with Share and Clear.
class ErrorLogScreen extends ConsumerStatefulWidget {
  const ErrorLogScreen({super.key});

  @override
  ConsumerState<ErrorLogScreen> createState() => _ErrorLogScreenState();
}

class _ErrorLogScreenState extends ConsumerState<ErrorLogScreen> {
  late final ErrorLog _log = ref.read(errorLogProvider);

  /// The entries showing their details, by time and message.
  final _open = <(DateTime, String)>{};

  @override
  void initState() {
    super.initState();
    // Opening the log is seeing it: the "new" count in Settings goes.
    _log.markSeen();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    final type = context.theme.typography.body;
    return ListenableBuilder(
      listenable: _log,
      builder: (context, _) {
        final entries = _log.entries;
        return AppPage(
          title: 'Error log',
          body: entries.isEmpty
              ? Center(
                  child: Text('No errors recorded.', style: TextStyle(color: c.mutedText)),
                )
              : ListView(
                  padding: pagePadding(context),
                  children: [
                    for (final e in entries)
                      AppCard(
                        semanticsLabel: e.message,
                        onPress: () => setState(() {
                          final key = (e.time, e.message);
                          _open.contains(key) ? _open.remove(key) : _open.add(key);
                        }),
                        child: _entry(e, open: _open.contains((e.time, e.message)), c: c, type: type),
                      ),
                  ],
                ),
          footer: SafeArea(
            top: false,
            child: MaxWidth(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: FButton(
                        variant: .outline,
                        onPress: entries.isEmpty ? null : _share,
                        prefix: const Icon(FLucideIcons.share2),
                        child: const ButtonLabel('Share'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FButton(
                        variant: .outline,
                        onPress: entries.isEmpty ? null : _clear,
                        prefix: const Icon(FLucideIcons.trash2),
                        child: const ButtonLabel('Clear'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _entry(ErrorEntry e, {required bool open, required AppPalette c, required FTypeface type}) {
    final where = [_when(e.time), if (e.screen.isNotEmpty) e.screen, if (e.count > 1) '${e.count} times'].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          e.message,
          maxLines: open ? null : 2,
          overflow: open ? null : TextOverflow.ellipsis,
          style: type.sm.copyWith(color: c.text, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Text(where, style: type.xs.copyWith(color: c.mutedText)),
        if (open) ...[
          const SizedBox(height: 8),
          Text(e.device, style: type.xs.copyWith(color: c.mutedText)),
          if (e.stack.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              e.stack,
              style: type.xs.copyWith(color: c.text, fontFamily: 'monospace'),
            ),
          ],
        ],
      ],
    );
  }

  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  /// "4 Dec, 09:05", in the device's own time.
  static String _when(DateTime t) {
    final l = t.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${l.day} ${_months[l.month - 1]}, ${two(l.hour)}:${two(l.minute)}';
  }

  Future<void> _share() async {
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, 'error-log.txt'));
    await file.writeAsString(_log.asText());
    await SharePlus.instance.share(ShareParams(files: [XFile(file.path)], subject: 'Lectrical Learn error log'));
  }

  Future<void> _clear() async {
    final ok = await confirmDialog(
      context,
      title: 'Clear the error log?',
      body: 'This removes every error recorded on this device.',
      confirm: 'Clear',
      destructive: true,
    );
    if (ok) await _log.clear();
  }
}
