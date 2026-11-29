import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:bank_format/bank_format.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../../core/clock.dart';
import '../../../core/settings.dart';
import 'bank_store.dart';

enum UpdateStatus { upToDate, updated, offline, failed }

class UpdateResult {
  const UpdateResult(this.status, this.messages);

  final UpdateStatus status;
  final List<String> messages;
}

/// Downloads banks from the GitHub repo in settings.
///
/// It asks GitHub for the branch's latest commit. If that commit is the one
/// already installed, nothing is downloaded. Otherwise the repo zip for that
/// commit is downloaded, every bank is checked, and only banks that pass and
/// actually changed replace the copy on the phone.
class BankUpdater {
  BankUpdater(this._client, this._store, this._settings, this._now, {this.timeout = const Duration(seconds: 30)});

  /// How long to wait for GitHub before treating the phone as offline.
  final Duration timeout;

  final http.Client _client;
  final BankStore _store;
  final SettingsRepository _settings;
  final DateTime Function() _now;

  static const _offline = "Couldn't reach GitHub. Your banks still work offline.";

  /// Runs [update] if the last check was more than a day ago; otherwise null.
  Future<UpdateResult?> autoUpdateIfDue() async {
    final last = _settings.lastUpdateCheck;
    if (last != null && _now().difference(last) < const Duration(hours: 24)) return null;
    return update();
  }

  Future<UpdateResult> update() async {
    try {
      return await _update();
    } on SocketException {
      return const UpdateResult(UpdateStatus.offline, [_offline]);
    } on http.ClientException {
      return const UpdateResult(UpdateStatus.offline, [_offline]);
    } on TimeoutException {
      return const UpdateResult(UpdateStatus.offline, [_offline]);
    } catch (_) {
      // e.g. a Wi-Fi sign-in page instead of GitHub, or a damaged download.
      return const UpdateResult(UpdateStatus.failed, ['Something went wrong while updating. Try again later.']);
    }
  }

  Future<UpdateResult> _update() async {
    final repo = _settings.banksRepo;
    final branch = _settings.banksBranch;
    final token = await _settings.readToken(TokenKind.phoneRead);
    final headers = {
      'Accept': 'application/vnd.github+json',
      'Authorization': ?(token == null ? null : 'Bearer $token'),
    };

    final String sha;
    final List<int> zipBytes;
    try {
      final commit = await _client.get(Uri.parse('https://api.github.com/repos/$repo/commits/$branch'), headers: headers).timeout(timeout);
      if (commit.statusCode == 404) {
        return UpdateResult(UpdateStatus.failed, ['Repo or branch not found: $repo@$branch']);
      }
      if (commit.statusCode != 200) {
        return UpdateResult(UpdateStatus.failed, ['GitHub replied with an error (${commit.statusCode}). Try again later.']);
      }
      sha = (jsonDecode(commit.body) as Map<String, Object?>)['sha'] as String;
      if (sha == _settings.installedSha) {
        await _settings.setLastUpdateCheck(_now());
        return const UpdateResult(UpdateStatus.upToDate, ['Up to date']);
      }
      final zip = await _client.get(Uri.parse('https://codeload.github.com/$repo/zip/$sha'), headers: headers).timeout(timeout);
      if (zip.statusCode != 200) {
        return UpdateResult(UpdateStatus.failed, ['Download failed (${zip.statusCode}). Try again later.']);
      }
      zipBytes = zip.bodyBytes;
    } on SocketException {
      return const UpdateResult(UpdateStatus.offline, [_offline]);
    } on http.ClientException {
      return const UpdateResult(UpdateStatus.offline, [_offline]);
    }

    final files = _unzipWithoutTopFolder(zipBytes);
    final source = MemorySource(files);
    final online = await loadBanksRepo(source);
    final before = {
      for (final r in await _store.load())
        if (r.bank != null) r.bank!.meta.id: r.bank!.allQuestions.length,
    };
    final hashes = await _store.installedHashes();
    final messages = <String>[];
    var updated = false;
    var failed = false;

    for (final r in online) {
      final bank = r.bank;
      if (!r.isValid) {
        failed = true;
        messages.add('${bank?.meta.title ?? r.folder} has errors in the online copy — kept your current version');
        continue;
      }
      final hash = await bankContentHash(source, r.folder);
      if (hashes[bank!.meta.id] == hash) continue;
      await _store.replaceBank(r.folder, {
        for (final e in files.entries)
          if (e.key.startsWith('${r.folder}/')) e.key: e.value,
      });
      hashes[bank.meta.id] = hash;
      updated = true;
      final added = bank.allQuestions.length - (before[bank.meta.id] ?? 0);
      messages.add('${bank.meta.title} updated${added > 0 ? ': $added new questions' : ''}');
    }

    await _store.saveHashes(hashes);
    await _settings.setInstalledSha(sha);
    await _settings.setLastUpdateCheck(_now());
    if (updated) return UpdateResult(UpdateStatus.updated, messages);
    if (failed) return UpdateResult(UpdateStatus.failed, messages);
    return const UpdateResult(UpdateStatus.upToDate, ['Up to date']);
  }

  /// GitHub zips put everything under `<repo>-<sha>/`; drop that folder.
  static Map<String, List<int>> _unzipWithoutTopFolder(List<int> bytes) {
    final archive = ZipDecoder().decodeBytes(bytes);
    return {
      for (final f in archive.files)
        if (f.isFile && f.name.contains('/')) f.name.substring(f.name.indexOf('/') + 1): f.content,
    };
  }
}

final bankUpdaterProvider = Provider<BankUpdater>(
  (ref) => BankUpdater(http.Client(), ref.watch(bankStoreProvider), ref.watch(settingsProvider), ref.watch(clockProvider)),
);
