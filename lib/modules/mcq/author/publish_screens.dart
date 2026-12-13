import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/palette.dart';
import '../../../core/widgets/area_box.dart';
import '../../../core/layout.dart';
import '../../../core/secrets.dart';
import '../../../core/settings.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/secret_field.dart';
import 'author_controller.dart';
import 'git_publisher.dart';
import 'regs_source.dart';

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
  late final _regs = TextEditingController(text: _s.regsPath);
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

  /// Saves the settings, or returns why they can't be saved (and saves
  /// nothing). A token or password in the address, an unsafe branch name or
  /// something that isn't a GitHub token are all refused.
  @override
  void dispose() {
    _token.clear();
    for (final c in [_url, _branch, _folder, _name, _email, _vscode, _regs, _token]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<String?> _save() async {
    final url = _url.text.trim();
    final token = _token.text.trim();
    final problem = publishUrlProblem(url) ??
        (isSafeBranch(_branch.text.trim()) ? null : 'That branch name is not allowed.') ??
        (token.isEmpty || isGitHubToken(token) ? null : "That doesn't look like a GitHub access token.");
    if (problem != null) {
      _token.clear();
      if (mounted) setState(() => _message = '$problem Nothing was saved.');
      return problem;
    }
    final folderChanged = _folder.text.trim() != _s.localBanksPath;
    await _s.setPublishRepoUrl(url);
    await _s.setPublishBranch(_branch.text.trim());
    await _s.setLocalBanksPath(_folder.text.trim());
    await _s.setAuthorName(_name.text.trim());
    await _s.setAuthorEmail(_email.text.trim());
    await _s.setVsCodePath(_vscode.text.trim());
    if (_regs.text.trim() != _s.regsPath) {
      await _s.setRegsPath(_regs.text.trim());
      ref.invalidate(regsTargetsProvider);
    }
    if (token.isNotEmpty) {
      await _s.writeToken(TokenKind.publish, token);
      _token.clear();
      _hasToken = true;
    }
    if (folderChanged) ref.invalidate(authorControllerProvider);
    if (mounted) setState(() => _message = folderChanged ? 'Saved. Restart the app to use the new folder for learning too.' : 'Saved');
    return null;
  }

  Future<void> _do(Future<String> Function() action) async {
    setState(() => _busy = true);
    if (await _save() != null) {
      if (mounted) setState(() => _busy = false);
      return;
    }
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
    final c = context.colours;
    Widget field(TextEditingController controller, String label, {bool obscure = false, String? helper}) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: FTextField(
            control: .managed(controller: controller),
            obscureText: obscure,
            label: Text(label),
            description: helper == null ? null : Text(helper),
          ),
        );
    return AppPage(
      title: 'Publishing settings',
      body: ListView(
        padding: pagePadding(context, maxWidth: formWidth),
        children: [
          AreaBox(area: Area.violet, title: 'Banks repository', children: [
            field(_url, 'Banks repo URL', helper: 'e.g. https://github.com/lectrical/question-banks.git'),
            field(_branch, 'Branch'),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: field(_folder, 'Local folder')),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(top: 22),
                child: FButton.icon(
                  variant: .outline,
                  semanticsLabel: 'Choose folder',
                  onPress: () async {
                    final dir = await FilePicker.pickDirectory();
                    if (dir != null) setState(() => _folder.text = dir.toFilePath());
                  },
                  child: const Icon(FLucideIcons.folderOpen),
                ),
              ),
            ]),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SecretField(
                controller: _token,
                label: 'GitHub access token',
                description: _hasToken
                    ? 'A token is saved securely in Windows. Type a new one to replace it.'
                    : 'Fine-grained token with "Contents: read and write" on the banks repo only. Set an expiry date.',
              ),
            ),
            if (_hasToken)
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: FButton(
                    variant: .ghost,
                    size: .sm,
                    mainAxisSize: MainAxisSize.min,
                    onPress: () async {
                      await _s.writeToken(TokenKind.publish, null);
                      setState(() => _hasToken = false);
                    },
                    prefix: const Icon(FLucideIcons.trash2),
                    child: const Text('Clear token'),
                  ),
                ),
              ),
          ]),
          AreaBox(area: Area.coral, title: 'Checked regulations', children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: field(
                  _regs,
                  'Checked regulations (.regs folder)',
                  helper: 'Shown beside a question while you write it. Kept on this computer only.',
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(top: 22),
                child: FButton.icon(
                  variant: .outline,
                  semanticsLabel: 'Choose the checked regulations folder',
                  onPress: () async {
                    final dir = await FilePicker.pickDirectory();
                    if (dir != null) setState(() => _regs.text = dir.toFilePath());
                  },
                  child: const Icon(FLucideIcons.folderOpen),
                ),
              ),
            ]),
          ]),
          AreaBox(area: Area.pink, title: 'Commit author', children: [
            field(_name, 'Commit author name'),
            field(_email, 'Commit author email'),
          ]),
          AreaBox(area: Area.slate, title: 'VS Code', children: [
            field(_vscode, 'VS Code (code.cmd) path'),
          ]),
          Wrap(spacing: 8, runSpacing: 8, children: [
            FButton(mainAxisSize: MainAxisSize.min, onPress: _busy ? null : _save, child: const Text('Save')),
            FButton(
              variant: .outline,
              mainAxisSize: MainAxisSize.min,
              onPress: _busy
                  ? null
                  : () => _do(() async {
                        final outcome = await publisher.clone();
                        // Show the new folder in the author area straight away.
                        if (outcome.status == PublishStatus.published) await ref.read(authorControllerProvider.notifier).reload();
                        return outcome.message;
                      }),
              child: const Text('Clone'),
            ),
            FButton(
              variant: .outline,
              mainAxisSize: MainAxisSize.min,
              onPress: _busy ? null : () => _do(publisher.testConnection),
              child: const Text('Test connection'),
            ),
            FButton(
              variant: .outline,
              mainAxisSize: MainAxisSize.min,
              onPress: () async {
                try {
                  await Process.start(_vscode.text.trim(), [_folder.text.trim()], runInShell: true);
                } on ProcessException {
                  setState(() => _message = 'Couldn\'t start VS Code. Check its path above.');
                }
              },
              child: const Text('Open folder in VS Code'),
            ),
          ]),
          if (_busy) const Padding(padding: EdgeInsets.only(top: 12), child: FCircularProgress()),
          if (_message != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_message!, style: TextStyle(color: c.text))),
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
    final c = context.colours;
    final byBank = <String, List<ChangedFile>>{};
    for (final f in changes ?? const <ChangedFile>[]) {
      byBank.putIfAbsent(f.bankFolder.isEmpty ? 'Other files' : f.bankFolder, () => []).add(f);
    }
    String two(int v) => v.toString().padLeft(2, '0');
    return AppPage(
      title: 'Publish',
      body: ListView(
        padding: pagePadding(context, maxWidth: formWidth),
        children: [
          if (issues.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: StatusBox(
                status: c.wrong,
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Fix these before publishing', style: TextStyle(fontWeight: FontWeight.bold)),
                  for (final i in issues) Text(i.toString()),
                ]),
              ),
            ),
          AreaBox(area: Area.violet, title: 'Changes', children: [
            if (changes == null) const FCircularProgress(),
            if (changes != null && changes.isEmpty) Text('No changes since the last publish.', style: TextStyle(color: c.mutedText)),
            for (final e in byBank.entries) ...[
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(e.key, style: TextStyle(fontWeight: FontWeight.bold, color: c.text)),
              ),
              for (final f in e.value)
                Text('  ${f.status.trim()}  ${f.path}', style: TextStyle(fontFamily: 'Consolas', color: c.text)),
            ],
          ]),
          AreaBox(area: Area.slate, title: 'Send', children: [
            FTextField(control: .managed(controller: _message), label: const Text('Description of the change')),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              FButton(
                mainAxisSize: MainAxisSize.min,
                onPress: _busy || issues.isNotEmpty
                    ? null
                    : () => _run(() => _publisher.publish(_message.text.trim().isEmpty ? 'Update banks' : _message.text.trim())),
                prefix: const Icon(FLucideIcons.cloudUpload),
                child: const Text('Publish'),
              ),
              FButton(
                variant: .outline,
                mainAxisSize: MainAxisSize.min,
                onPress: _busy ? null : () => _run(_publisher.getLatest),
                prefix: const Icon(FLucideIcons.cloudDownload),
                child: const Text('Get latest'),
              ),
            ]),
          ]),
          if (_busy) const Padding(padding: EdgeInsets.only(top: 12), child: FCircularProgress()),
          if (_outcome != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                _outcome!.message,
                style: TextStyle(color: _outcome!.status == PublishStatus.published ? c.correctText : c.wrongText),
              ),
            ),
          if (_lastPublished != null)
            Text('Last published: ${two(_lastPublished!.hour)}:${two(_lastPublished!.minute)}', style: TextStyle(color: c.mutedText)),
        ],
      ),
    );
  }
}
