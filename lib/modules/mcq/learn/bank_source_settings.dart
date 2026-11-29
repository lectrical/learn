import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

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
    String two(int v) => v.toString().padLeft(2, '0');
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Question banks', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          TextField(
            controller: _repo,
            decoration: const InputDecoration(labelText: 'GitHub repo (owner/name)', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _branch,
            decoration: const InputDecoration(labelText: 'Branch', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _token,
            obscureText: true,
            decoration: InputDecoration(
              labelText: 'Access token (only for a private repo)',
              helperText: _hasToken ? 'A token is saved' : null,
              border: const OutlineInputBorder(),
              suffixIcon: _hasToken
                  ? IconButton(
                      tooltip: 'Remove token',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        await _settings.writeToken(TokenKind.phoneRead, null);
                        setState(() => _hasToken = false);
                      },
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _busy ? null : _update,
            icon: _busy
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.sync),
            label: const Text('Update banks'),
          ),
          if (last != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Last checked ${two(last.day)}/${two(last.month)}/${last.year} ${two(last.hour)}:${two(last.minute)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          for (final m in _messages)
            Padding(padding: const EdgeInsets.only(top: 6), child: Text(m)),
        ],
      ),
    );
  }
}
