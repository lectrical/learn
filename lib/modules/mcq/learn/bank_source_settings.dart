import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/layout.dart';
import '../../../core/settings.dart';
import '../data/bank_store.dart';
import '../data/bank_updater.dart';
import 'mcq_providers.dart';

/// Settings → Question banks: where the phone downloads banks from, and the
/// Update banks button.
class BankSourceSettings extends ConsumerStatefulWidget {
  const BankSourceSettings({super.key});

  @override
  ConsumerState<BankSourceSettings> createState() => _BankSourceSettingsState();
}

class _BankSourceSettingsState extends ConsumerState<BankSourceSettings> {
  late final SettingsRepository _settings = ref.read(settingsProvider);
  late final _repo = TextEditingController(text: _settings.banksRepo);
  late final _branch = TextEditingController(text: _settings.banksBranch);
  final _token = TextEditingController();
  bool _hasToken = false;
  bool _busy = false;
  List<String> _messages = const [];

  @override
  void initState() {
    super.initState();
    _settings.readToken(TokenKind.phoneRead).then((t) {
      if (mounted) setState(() => _hasToken = t != null);
    });
  }

  @override
  void dispose() {
    _repo.dispose();
    _branch.dispose();
    _token.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_repo.text.trim() != _settings.banksRepo) await _settings.setBanksRepo(_repo.text.trim());
    if (_branch.text.trim() != _settings.banksBranch) await _settings.setBanksBranch(_branch.text.trim());
    if (_token.text.trim().isNotEmpty) {
      await _settings.writeToken(TokenKind.phoneRead, _token.text.trim());
      _token.clear();
      setState(() => _hasToken = true);
    }
  }

  Future<void> _update() async {
    setState(() => _busy = true);
    final UpdateResult result;
    try {
      await _save();
      result = await ref.read(bankUpdaterProvider).update();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (result.status == UpdateStatus.updated) {
      ref.invalidate(bankLoadProvider);
      ref.invalidate(bankStatsProvider);
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _messages = result.messages;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final last = _settings.lastUpdateCheck?.toLocal();
    final c = context.colours;
    final type = context.theme.typography.body;
    String two(int v) => v.toString().padLeft(2, '0');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeading('Question banks'),
        FTextField(control: .managed(controller: _repo), label: const Text('GitHub repo (owner/name)')),
        const SizedBox(height: 12),
        FTextField(control: .managed(controller: _branch), label: const Text('Branch')),
        const SizedBox(height: 12),
        FTextField(
          control: .managed(controller: _token),
          obscureText: true,
          label: const Text('Access token (only for a private repo)'),
          description: _hasToken ? const Text('A token is saved') : null,
        ),
        if (_hasToken)
          Align(
            alignment: Alignment.centerLeft,
            child: FButton(
              variant: .ghost,
              size: .sm,
              mainAxisSize: MainAxisSize.min,
              semanticsLabel: 'Remove token',
              onPress: () async {
                await _settings.writeToken(TokenKind.phoneRead, null);
                setState(() => _hasToken = false);
              },
              prefix: const Icon(FLucideIcons.trash2),
              child: const Text('Remove token'),
            ),
          ),
        const SizedBox(height: 12),
        FButton(
          onPress: _busy ? null : _update,
          prefix: _busy ? const FCircularProgress(size: .sm) : const Icon(FLucideIcons.refreshCw),
          child: const Text('Update banks'),
        ),
        if (last != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Last checked ${two(last.day)}/${two(last.month)}/${last.year} ${two(last.hour)}:${two(last.minute)}',
              style: type.sm.copyWith(color: c.mutedText),
            ),
          ),
        for (final m in _messages)
          Padding(padding: const EdgeInsets.only(top: 6), child: Text(m, style: type.md.copyWith(color: c.text))),
      ],
    );
  }
}
