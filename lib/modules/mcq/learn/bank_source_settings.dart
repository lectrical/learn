import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/layout.dart';
import '../../../core/secrets.dart';
import '../../../core/widgets/secret_field.dart';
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
    _token.clear();
    _token.dispose();
    super.dispose();
  }

  /// Saves the repo, branch and token. Nothing is saved, and the reason is
  /// returned, if any of them isn't safe to use.
  Future<String?> _save() async {
    final repo = _repo.text.trim();
    final branch = _branch.text.trim();
    final token = _token.text.trim();
    if (!isSafeRepoSlug(repo)) return 'The repo must be owner/name, like lectrical/question-banks.';
    if (!isSafeBranch(branch)) return 'That branch name is not allowed.';
    if (token.isNotEmpty && !isGitHubToken(token)) {
      _token.clear();
      return "That doesn't look like a GitHub access token. Nothing was saved.";
    }
    if (repo != _settings.banksRepo) await _settings.setBanksRepo(repo);
    if (branch != _settings.banksBranch) await _settings.setBanksBranch(branch);
    if (token.isNotEmpty) {
      await _settings.writeToken(TokenKind.phoneRead, token);
      _token.clear();
      setState(() => _hasToken = true);
    }
    return null;
  }

  Future<void> _update() async {
    setState(() => _busy = true);
    final UpdateResult result;
    try {
      if (await _save() case final problem?) {
        setState(() => _messages = [problem]);
        return;
      }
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
        SecretField(
          controller: _token,
          label: 'Access token (only for a private repo)',
          description: _hasToken
              ? 'A token is saved securely on this phone. Type a new one to replace it.'
              : 'Fine-grained token with read-only "Contents" access to the banks repo only.',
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
