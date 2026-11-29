import 'dart:io';

import 'package:bank_format/bank_format.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../../core/settings.dart';

class GitResult {
  const GitResult(this.exitCode, this.stdout, this.stderr);

  final int exitCode;
  final String stdout;
  final String stderr;

  bool get ok => exitCode == 0;
}

/// Runs the system `git`.
///
/// Saved credentials are never used (`credential.helper` is emptied) and git
/// never prompts. When a token is given it is handed to git for this one
/// command through a throwaway GIT_ASKPASS script and an environment variable,
/// so it is never written to `.git/config`, a remote URL or the output.
class GitRunner {
  GitRunner({this.executable = 'git'});

  final String executable;

  Future<GitResult> run(List<String> args, {required String workingDir, String? token}) async {
    final env = <String, String>{'GIT_TERMINAL_PROMPT': '0'};
    Directory? askpassDir;
    if (token != null) {
      askpassDir = await Directory.systemTemp.createTemp('lectrical_askpass_');
      final script = Platform.isWindows
          ? File(p.join(askpassDir.path, 'askpass.cmd'))
          : File(p.join(askpassDir.path, 'askpass.sh'));
      await script.writeAsString(Platform.isWindows
          ? '@echo off\r\necho %~1 | findstr /i "Username" >nul && (echo x-access-token) || (echo %LECTRICAL_GIT_TOKEN%)\r\n'
          : '#!/bin/sh\ncase "\$1" in *Username*) echo x-access-token ;; *) echo "\$LECTRICAL_GIT_TOKEN" ;; esac\n');
      if (!Platform.isWindows) await Process.run('chmod', ['700', script.path]);
      env['GIT_ASKPASS'] = script.path;
      env['LECTRICAL_GIT_TOKEN'] = token;
    }
    try {
      final r = await Process.run(
        executable,
        ['-c', 'credential.helper=', ...args],
        workingDirectory: workingDir,
        environment: env,
      );
      return GitResult(r.exitCode, redact('${r.stdout}', token), redact('${r.stderr}', token));
    } on ProcessException catch (e) {
      return GitResult(127, '', 'Git is not installed or not on PATH (${e.message})');
    } finally {
      if (askpassDir != null && await askpassDir.exists()) await askpassDir.delete(recursive: true);
    }
  }

  /// [text] with every copy of [token] replaced by `***`.
  static String redact(String text, String? token) =>
      token == null || token.isEmpty ? text : text.replaceAll(token, '***');
}

class ChangedFile {
  const ChangedFile(this.path, this.bankFolder, this.status);

  final String path;

  /// `banks/<name>` when the file belongs to a bank, otherwise empty.
  final String bankFolder;

  /// The two-letter `git status --porcelain` code.
  final String status;
}

enum PublishStatus { published, nothingToPublish, blockedByErrors, conflict, authFailed, failed }

class PublishOutcome {
  const PublishOutcome(this.status, this.message);

  final PublishStatus status;
  final String message;
}

/// Publishes the author's local banks repo to GitHub with the system git.
class GitPublisher {
  GitPublisher(this._git, this._settings, this._validate);

  final GitRunner _git;
  final SettingsRepository _settings;
  final Future<List<LoadResult>> Function() _validate;

  static const conflictMessage =
      'The online copy changed in a way that clashes with yours. Open the folder in VS Code to fix it.';
  static const authMessage = 'GitHub rejected the token. Check it in Publishing settings.';
  static final _authFailure = RegExp('Authentication failed|403|could not read Username|Permission denied', caseSensitive: false);

  String get _repo => _settings.localBanksPath;
  Future<String?> get _token => _settings.readToken(TokenKind.publish);

  Future<GitResult> _run(List<String> args, {bool withToken = false}) async =>
      _git.run(args, workingDir: _repo, token: withToken ? await _token : null);

  PublishOutcome _failure(GitResult r) => _authFailure.hasMatch(r.stderr)
      ? const PublishOutcome(PublishStatus.authFailed, authMessage)
      : PublishOutcome(PublishStatus.failed, r.stderr.trim().isEmpty ? 'Git failed (${r.exitCode})' : r.stderr.trim());

  /// Clones the banks repo into the local folder from settings.
  Future<PublishOutcome> clone() async {
    final dir = Directory(_repo);
    if (await dir.exists() && !await dir.list().isEmpty) {
      return PublishOutcome(PublishStatus.failed, 'The folder $_repo already has files in it');
    }
    await dir.parent.create(recursive: true);
    final r = await _git.run(
      ['clone', '--branch', _settings.publishBranch, _settings.publishRepoUrl, _repo],
      workingDir: dir.parent.path,
      token: await _token,
    );
    return r.ok ? const PublishOutcome(PublishStatus.published, 'Cloned') : _failure(r);
  }

  /// Checks that the repo can be read, and that a push would be accepted.
  Future<String> testConnection() async {
    final read = await _git.run(['ls-remote', '--heads', _settings.publishRepoUrl], workingDir: Directory.systemTemp.path, token: await _token);
    if (!read.ok) return 'Can read ✗   ${_failure(read).message}';
    if (!await Directory(p.join(_repo, '.git')).exists()) return 'Can read ✓   Local folder is not cloned yet';
    final push = await _run(['push', '--dry-run', 'origin', 'HEAD:${_settings.publishBranch}'], withToken: true);
    return push.ok ? 'Can read ✓   Can push ✓' : 'Can read ✓   Can push ✗   ${_failure(push).message}';
  }

  /// Files changed since the last commit.
  Future<List<ChangedFile>> changes() async {
    final r = await _run(['status', '--porcelain', '--untracked-files=all']);
    return [
      for (final line in r.stdout.split('\n'))
        if (line.length > 3)
          () {
            final path = line.substring(3).trim().replaceAll('"', '');
            final parts = path.split('/');
            return ChangedFile(path, parts.length > 2 && parts[0] == 'banks' ? '${parts[0]}/${parts[1]}' : '', line.substring(0, 2));
          }(),
    ];
  }

  /// "Update" followed by the titles of the banks with changes.
  Future<String> defaultMessage() async {
    final folders = {for (final c in await changes()) if (c.bankFolder.isNotEmpty) c.bankFolder};
    if (folders.isEmpty) return 'Update banks';
    final results = await _validate();
    final titles = [for (final f in folders) results.where((r) => r.folder == f).firstOrNull?.bank?.meta.title ?? f.split('/').last];
    return 'Update ${titles.join(', ')}';
  }

  /// Checks, commits, rebases onto the online copy and pushes. Never forces.
  Future<PublishOutcome> publish(String message) async {
    final problems = [for (final r in await _validate()) ...r.issues];
    if (problems.isNotEmpty) {
      return PublishOutcome(PublishStatus.blockedByErrors, 'Fix the problems first: ${problems.length} problem(s)');
    }
    final changed = await changes();
    final ahead = await _run(['rev-list', '--count', '@{u}..HEAD']);
    if (changed.isEmpty && ahead.stdout.trim() == '0') {
      return const PublishOutcome(PublishStatus.nothingToPublish, 'Nothing to publish');
    }
    if (changed.isNotEmpty) {
      var r = await _run(['add', '-A']);
      if (!r.ok) return _failure(r);
      r = await _run(['-c', 'user.name=${_settings.authorName}', '-c', 'user.email=${_settings.authorEmail}', 'commit', '-q', '-m', message]);
      if (!r.ok) return _failure(r);
    }
    final pulled = await _pullRebase();
    if (pulled != null) return pulled;
    // Changes brought in from GitHub can break a bank even without a clash
    // (or the online copy was already broken). Check again before pushing.
    final after = [for (final r in await _validate()) ...r.issues];
    if (after.isNotEmpty) {
      return PublishOutcome(
        PublishStatus.blockedByErrors,
        'The online copy has problems, so nothing was published. Your change is saved on this PC. First problem: ${after.first}',
      );
    }
    final pushed = await _run(['push', '-q', 'origin', 'HEAD:${_settings.publishBranch}'], withToken: true);
    if (!pushed.ok) return _failure(pushed);
    return const PublishOutcome(PublishStatus.published, 'Published');
  }

  /// Brings in changes pushed from elsewhere (e.g. by an AI assistant).
  Future<PublishOutcome> getLatest() async => await _pullRebase() ?? const PublishOutcome(PublishStatus.published, 'Up to date with GitHub');

  /// Null on success; otherwise what went wrong. A clash is undone so the
  /// folder is left as it was, with the local commit kept.
  Future<PublishOutcome?> _pullRebase() async {
    final r = await _run(
      ['-c', 'user.name=${_settings.authorName}', '-c', 'user.email=${_settings.authorEmail}', 'pull', '-q', '--rebase', 'origin', _settings.publishBranch],
      withToken: true,
    );
    if (r.ok) return null;
    if (await Directory(p.join(_repo, '.git', 'rebase-merge')).exists() || await Directory(p.join(_repo, '.git', 'rebase-apply')).exists()) {
      await _run(['rebase', '--abort']);
      return const PublishOutcome(PublishStatus.conflict, conflictMessage);
    }
    return _failure(r);
  }
}

final gitPublisherProvider = Provider<GitPublisher>((ref) {
  final settings = ref.watch(settingsProvider);
  return GitPublisher(GitRunner(), settings, () => loadBanksRepo(DirectorySource(settings.localBanksPath)));
});
