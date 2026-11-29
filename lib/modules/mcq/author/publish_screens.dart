import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/layout.dart';
import '../../../core/settings.dart';
import 'author_controller.dart';
import 'git_publisher.dart';

/// Settings → Publishing: where the banks repo is, who commits, and the token.
class PublishingSettingsScreen extends ConsumerStatefulWidget {
  const PublishingSettingsScreen({super.key});

  @override
  ConsumerState<PublishingSettingsScreen> createState() => _PublishingSettingsScreenState();
}

class _PublishingSettingsScreenState extends ConsumerState<PublishingSettingsScreen> {
  late final SettingsRepository _s = ref.read(settingsProvider);
  late final _url = TextEditingController(text: _s.publishRepoUrl);
  late final _branch = TextEditingController(text: _s.publishBranch);
  late final _folder = TextEditingController(text: _s.localBanksPath);
  late final _name = TextEditingController(text: _s.authorName);
  late final _email = TextEditingController(text: _s.authorEmail);
  late final _vscode = TextEditingController(text: _s.vsCodePath);
  final _token = TextEditingController();
  bool _hasToken = false;
  bool _busy = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _s.readToken(TokenKind.publish).then((t) {
      if (mounted) setState(() => _hasToken = t != null);
    });
  }

  Future<void> _save() async {
    final folderChanged = _folder.text.trim() != _s.localBanksPath;
    await _s.setPublishRepoUrl(_url.text.trim());
    await _s.setPublishBranch(_branch.text.trim());
    await _s.setLocalBanksPath(_folder.text.trim());
    await _s.setAuthorName(_name.text.trim());
    await _s.setAuthorEmail(_email.text.trim());
    await _s.setVsCodePath(_vscode.text.trim());
    if (_token.text.trim().isNotEmpty) {
      await _s.writeToken(TokenKind.publish, _token.text.trim());
      _token.clear();
      _hasToken = true;
    }
    if (folderChanged) ref.invalidate(authorControllerProvider);
    if (mounted) setState(() => _message = folderChanged ? 'Saved. Restart the app to use the new folder for learning too.' : 'Saved');
  }

  Future<void> _do(Future<String> Function() action) async {
    setState(() => _busy = true);
    await _save();
    final message = await action();
    if (mounted) {
      setState(() {
        _busy = false;
        _message = message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final publisher = ref.read(gitPublisherProvider);
    Widget field(TextEditingController c, String label, {bool obscure = false, String? helper, Widget? suffix}) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextField(
            controller: c,
            obscureText: obscure,
            decoration: InputDecoration(labelText: label, helperText: helper, suffixIcon: suffix, border: const OutlineInputBorder()),
          ),
        );
    return Scaffold(
      appBar: AppBar(title: const Text('Publishing settings')),
      body: ListView(
        padding: pagePadding(context, maxWidth: formWidth),
        children: [
          field(_url, 'Banks repo URL', helper: 'e.g. https://github.com/lectrical/question-banks.git'),
          field(_branch, 'Branch'),
          field(
            _folder,
            'Local folder',
            suffix: IconButton(
              tooltip: 'Choose folder',
              icon: const Icon(Icons.folder_open),
              onPressed: () async {
                final dir = await FilePicker.pickDirectory();
                if (dir != null) setState(() => _folder.text = dir.toFilePath());
              },
            ),
          ),
          field(_name, 'Commit author name'),
          field(_email, 'Commit author email'),
          field(
            _token,
            'GitHub access token',
            obscure: true,
            helper: _hasToken
                ? 'A token is saved securely. Type a new one to replace it.'
                : 'Fine-grained token with "Contents: read and write" on the banks repo only.',
            suffix: _hasToken
                ? IconButton(
                    tooltip: 'Clear token',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      await _s.writeToken(TokenKind.publish, null);
                      setState(() => _hasToken = false);
                    },
                  )
                : null,
          ),
          field(_vscode, 'VS Code (code.cmd) path'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            FilledButton(onPressed: _busy ? null : _save, child: const Text('Save')),
            OutlinedButton(
              onPressed: _busy
                  ? null
                  : () => _do(() async {
                        final outcome = await publisher.clone();
                        // Show the new folder in the author area straight away.
                        if (outcome.status == PublishStatus.published) await ref.read(authorControllerProvider.notifier).reload();
                        return outcome.message;
                      }),
              child: const Text('Clone'),
            ),
            OutlinedButton(onPressed: _busy ? null : () => _do(publisher.testConnection), child: const Text('Test connection')),
            OutlinedButton(
              onPressed: () async {
                try {
                  await Process.start(_vscode.text.trim(), [_folder.text.trim()], runInShell: true);
                } on ProcessException {
                  setState(() => _message = 'Couldn\'t start VS Code. Check its path above.');
                }
              },
              child: const Text('Open folder in VS Code'),
            ),
          ]),
          if (_busy) const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator()),
          if (_message != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_message!)),
        ],
      ),
    );
  }
}

/// Publish: what changed, any problems that block it, and the button.
class PublishScreen extends ConsumerStatefulWidget {
  const PublishScreen({super.key});

  @override
  ConsumerState<PublishScreen> createState() => _PublishScreenState();
}

class _PublishScreenState extends ConsumerState<PublishScreen> {
  final _message = TextEditingController();
  List<ChangedFile>? _changes;
  PublishOutcome? _outcome;
  DateTime? _lastPublished;
  bool _busy = false;

  GitPublisher get _publisher => ref.read(gitPublisherProvider);

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final changes = await _publisher.changes();
    final message = await _publisher.defaultMessage();
    if (!mounted) return;
    setState(() {
      _changes = changes;
      if (_message.text.isEmpty || _message.text.startsWith('Update ')) _message.text = message;
    });
  }

  Future<void> _run(Future<PublishOutcome> Function() action) async {
    setState(() => _busy = true);
    final outcome = await action();
    await ref.read(authorControllerProvider.notifier).reload();
    await _refresh();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _outcome = outcome;
      if (outcome.status == PublishStatus.published) _lastPublished = DateTime.now();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authorControllerProvider);
    final issues = [for (final b in state.banks) ...b.issues];
    final changes = _changes;
    final scheme = Theme.of(context).colorScheme;
    final byBank = <String, List<ChangedFile>>{};
    for (final c in changes ?? const <ChangedFile>[]) {
      byBank.putIfAbsent(c.bankFolder.isEmpty ? 'Other files' : c.bankFolder, () => []).add(c);
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Publish')),
      body: ListView(
        padding: pagePadding(context, maxWidth: formWidth),
        children: [
          if (issues.isNotEmpty)
            Card(
              color: scheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Fix these before publishing', style: TextStyle(color: scheme.onErrorContainer, fontWeight: FontWeight.bold)),
                  for (final i in issues) Text(i.toString(), style: TextStyle(color: scheme.onErrorContainer)),
                ]),
              ),
            ),
          Text('Changes', style: Theme.of(context).textTheme.titleMedium),
          if (changes == null) const LinearProgressIndicator(),
          if (changes != null && changes.isEmpty) const Text('No changes since the last publish.'),
          for (final e in byBank.entries) ...[
            Padding(padding: const EdgeInsets.only(top: 8), child: Text(e.key, style: const TextStyle(fontWeight: FontWeight.bold))),
            for (final c in e.value) Text('  ${c.status.trim()}  ${c.path}', style: const TextStyle(fontFamily: 'monospace')),
          ],
          const SizedBox(height: 16),
          TextField(controller: _message, decoration: const InputDecoration(labelText: 'Description of the change', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          Wrap(spacing: 8, children: [
            FilledButton.icon(
              onPressed: _busy || issues.isNotEmpty ? null : () => _run(() => _publisher.publish(_message.text.trim().isEmpty ? 'Update banks' : _message.text.trim())),
              icon: const Icon(Icons.cloud_upload),
              label: const Text('Publish'),
            ),
            OutlinedButton.icon(
              onPressed: _busy ? null : () => _run(_publisher.getLatest),
              icon: const Icon(Icons.cloud_download),
              label: const Text('Get latest'),
            ),
          ]),
          if (_busy) const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator()),
          if (_outcome != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                _outcome!.message,
                style: TextStyle(color: _outcome!.status == PublishStatus.published ? scheme.primary : scheme.error),
              ),
            ),
          if (_lastPublished != null) Text('Last published: ${TimeOfDay.fromDateTime(_lastPublished!).format(context)}'),
        ],
      ),
    );
  }
}
