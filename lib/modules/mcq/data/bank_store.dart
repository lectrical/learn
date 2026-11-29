import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:bank_format/bank_format.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

/// The question banks on this device.
///
/// On Windows, when the author's local banks repo is set up, banks are read
/// straight from it so edits show up at once. Everywhere else they live in
/// `<root>/banks`, filled from the starter copy on first launch and replaced
/// by downloads from GitHub.
class BankStore {
  BankStore({required this.root, required this.starterZip, this.authorRepoPath});

  final Future<Directory> Function() root;
  final Future<List<int>> Function() starterZip;
  final String? authorRepoPath;

  /// Loads every bank, installing the starter copy first if needed.
  Future<List<LoadResult>> load() async {
    final author = authorRepoPath;
    if (author != null && await Directory(p.join(author, 'banks')).exists()) {
      return loadBanksRepo(DirectorySource(author));
    }
    final dir = await root();
    final banks = Directory(p.join(dir.path, 'banks'));
    if (!await banks.exists() || await banks.list().isEmpty) {
      await _unzipTo(await starterZip(), dir.path);
    }
    return loadBanksRepo(DirectorySource(dir.path));
  }

  /// The folder banks are read from (for resolving image paths).
  Future<String> sourceRoot() async {
    final author = authorRepoPath;
    if (author != null && await Directory(p.join(author, 'banks')).exists()) return author;
    return (await root()).path;
  }

  /// Replaces the bank in [folder] (e.g. `banks/bs7671`) with [files], keyed
  /// by repo-relative path. Written to a temp folder first, then swapped in.
  Future<void> replaceBank(String folder, Map<String, List<int>> files) async {
    final dir = (await root()).path;
    final id = folder.split('/').last;
    final tmp = Directory(p.join(dir, 'banks-tmp', id));
    if (await tmp.exists()) await tmp.delete(recursive: true);
    for (final entry in files.entries) {
      if (!entry.key.startsWith('$folder/')) continue;
      final rel = entry.key.substring(folder.length + 1);
      final f = File(p.joinAll([tmp.path, ...rel.split('/')]));
      await f.parent.create(recursive: true);
      await f.writeAsBytes(entry.value);
    }
    final target = Directory(p.joinAll([dir, ...folder.split('/')]));
    if (await target.exists()) await target.delete(recursive: true);
    await target.parent.create(recursive: true);
    await tmp.rename(target.path);
    final tmpRoot = Directory(p.join(dir, 'banks-tmp'));
    if (await tmpRoot.exists()) await tmpRoot.delete(recursive: true);
  }

  /// Removes a bank that is no longer online.
  Future<void> removeBank(String folder) async {
    final target = Directory(p.joinAll([(await root()).path, ...folder.split('/')]));
    if (await target.exists()) await target.delete(recursive: true);
  }

  Future<File> get _hashFile async => File(p.join((await root()).path, 'bank_hashes.json'));

  /// Content hash of each installed bank, keyed by bank id.
  Future<Map<String, String>> installedHashes() async {
    final f = await _hashFile;
    if (!await f.exists()) return {};
    return (jsonDecode(await f.readAsString()) as Map).cast<String, String>();
  }

  Future<void> saveHashes(Map<String, String> hashes) async {
    final f = await _hashFile;
    await f.parent.create(recursive: true);
    await f.writeAsString(jsonEncode(hashes));
  }

  static Future<void> _unzipTo(List<int> zipBytes, String dir) async {
    final archive = ZipDecoder().decodeBytes(zipBytes);
    for (final entry in archive.files) {
      if (!entry.isFile) continue;
      final f = File(p.joinAll([dir, ...entry.name.split('/')]));
      await f.parent.create(recursive: true);
      await f.writeAsBytes(entry.content);
    }
  }
}

/// The device's bank store. Overridden in `main()`.
final bankStoreProvider = Provider<BankStore>(
  (ref) => throw UnimplementedError('bankStoreProvider must be overridden in main()'),
);

/// Every bank with its problems. Invalidate to reload from disk.
final bankLoadProvider = FutureProvider<List<LoadResult>>((ref) => ref.watch(bankStoreProvider).load());

/// The banks that loaded without problems, for learners.
final banksProvider = FutureProvider<List<Bank>>((ref) async {
  final results = await ref.watch(bankLoadProvider.future);
  return [for (final r in results) if (r.isValid) r.bank!];
});

/// Problems for each bank folder that has any.
final bankIssuesProvider = FutureProvider<Map<String, List<Issue>>>((ref) async {
  final results = await ref.watch(bankLoadProvider.future);
  return {for (final r in results) if (r.issues.isNotEmpty) r.folder: r.issues};
});
