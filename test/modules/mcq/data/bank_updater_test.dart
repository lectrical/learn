import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lectrical_learn/core/settings.dart';
import 'package:lectrical_learn/modules/mcq/data/bank_store.dart';
import 'package:lectrical_learn/modules/mcq/data/bank_updater.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The starter bank's files, keyed by repo-relative path.
Map<String, List<int>> starterFiles() {
  final zip = ZipDecoder().decodeBytes(File('assets/starter_banks.zip').readAsBytesSync());
  return {for (final f in zip.files) if (f.isFile) f.name: f.content};
}

/// A GitHub-style repo zip: every file under `question-banks-<sha>/`.
/// A real-looking 40-character commit id made from a short test name.
String commitId(String name) =>
    name.codeUnits.map((c) => c.toRadixString(16).padLeft(2, '0')).join().padRight(40, '0').substring(0, 40);

List<int> repoZip(String sha, Map<String, List<int>> files) {
  final archive = Archive();
  files.forEach((path, bytes) => archive.addFile(ArchiveFile('question-banks-$sha/$path', bytes.length, bytes)));
  return ZipEncoder().encode(archive);
}

/// The sample bank with one extra question added to a section.
Map<String, List<int>> withExtraQuestion() {
  final files = starterFiles();
  const path = 'banks/sample-electrical/sections/it-test-sequence.yaml';
  final text = utf8.decode(files[path]!);
  files[path] = utf8.encode('$text  - id: q-abcdef01\n    question: Extra?\n    answers: [a, {text: b, correct: true}]\n');
  return files;
}

class Fixture {
  Fixture(this.root, this.settings, this.store);

  final Directory root;
  final SettingsRepository settings;
  final BankStore store;
  final requests = <http.Request>[];

  BankUpdater updater({required String sha, Map<String, List<int>>? files, int commitStatus = 200, bool offline = false}) {
    final client = MockClient((request) async {
      requests.add(request);
      if (offline) throw http.ClientException('Failed host lookup');
      if (request.url.host == 'api.github.com') {
        return commitStatus == 200
            ? http.Response(jsonEncode({'sha': commitId(sha)}), 200)
            : http.Response('{"message":"Not Found"}', commitStatus);
      }
      return http.Response.bytes(repoZip(sha, files ?? starterFiles()), 200);
    });
    return BankUpdater(client, store, settings, () => DateTime.utc(2026, 11, 29, 12));
  }
}

Future<Fixture> makeFixture() async {
  SharedPreferences.setMockInitialValues({});
  final settings = SettingsRepository(await SharedPreferences.getInstance(), MemorySecretStore());
  final root = Directory.systemTemp.createTempSync('bank_updater_test_');
  addTearDown(() => root.deleteSync(recursive: true));
  final store = BankStore(root: () async => root, starterZip: () async => File('assets/starter_banks.zip').readAsBytesSync());
  await store.load(); // first launch installs the starter copy
  return Fixture(root, settings, store);
}

void main() {
  test('same sha downloads nothing', () async {
    final f = await makeFixture();
    await f.settings.setInstalledSha(commitId('abc123'));
    final r = await f.updater(sha: 'abc123').update();
    expect(r.status, UpdateStatus.upToDate);
    expect(r.messages, ['Up to date']);
    expect(f.requests.where((q) => q.url.host == 'codeload.github.com'), isEmpty);
    expect(f.requests.single.url.toString(), 'https://api.github.com/repos/lectrical/question-banks/commits/main');
  });

  test('updates changed bank and reports new questions', () async {
    final f = await makeFixture();
    final r = await f.updater(sha: 'new1', files: withExtraQuestion()).update();
    expect(r.status, UpdateStatus.updated);
    expect(r.messages, ['Electrical sample bank updated: 1 new questions']);
    final banks = await f.store.load();
    expect(banks.single.bank!.questionById('q-abcdef01'), isNotNull);
    expect(f.settings.installedSha, commitId('new1'));
    expect(f.settings.lastUpdateCheck, DateTime.utc(2026, 11, 29, 12));
    expect(f.requests.last.url.toString(), 'https://codeload.github.com/lectrical/question-banks/zip/${commitId('new1')}');
  });

  test('a bank whose content did not change is left alone', () async {
    final f = await makeFixture();
    await f.updater(sha: 'one').update();
    final r = await f.updater(sha: 'two').update(); // e.g. only the README changed
    expect(r.status, UpdateStatus.upToDate);
    expect(r.messages, ['Up to date']);
  });

  test('invalid bank keeps old copy while others update', () async {
    final f = await makeFixture();
    final files = withExtraQuestion();
    files['banks/broken/bank.yaml'] = utf8.encode('id: broken\ntitle: Broken bank\nsections:\n  - id: s\n    title: S\n    file: sections/s.yaml\n');
    files['banks/broken/sections/s.yaml'] = utf8.encode('section: s\nquestions:\n  - id: q-00000001\n    question: Q?\n    answers: [a, b]\n');
    final r = await f.updater(sha: 'mixed', files: files).update();
    expect(r.status, UpdateStatus.updated);
    expect(r.messages, contains('Electrical sample bank updated: 1 new questions'));
    expect(r.messages, contains('Broken bank has errors in the online copy — kept your current version'));
    expect(Directory('${f.root.path}/banks/broken').existsSync(), isFalse);
  });

  test('push made outside the app is picked up', () async {
    final f = await makeFixture();
    await f.settings.setInstalledSha('old');
    final r = await f.updater(sha: 'pushed-from-vscode', files: withExtraQuestion()).update();
    expect(r.status, UpdateStatus.updated);
  });

  test('offline returns offline status', () async {
    final f = await makeFixture();
    final r = await f.updater(sha: 'x', offline: true).update();
    expect(r.status, UpdateStatus.offline);
    expect(r.messages, ["Couldn't reach GitHub. Your banks still work offline."]);
  });

  test('404 reports repo not found', () async {
    final f = await makeFixture();
    final r = await f.updater(sha: 'x', commitStatus: 404).update();
    expect(r.status, UpdateStatus.failed);
    expect(r.messages, ['Repo or branch not found: lectrical/question-banks@main']);
  });

  test('token sent as bearer only when set', () async {
    final f = await makeFixture();
    await f.updater(sha: 'a').update();
    expect(f.requests.first.headers.containsKey('Authorization'), isFalse);
    await f.settings.writeToken(TokenKind.phoneRead, 'github_pat_11ABCDEFG0123456789_abcdefghijklmnopqrstuvwxyz');
    f.requests.clear();
    await f.updater(sha: 'b').update();
    expect(f.requests.first.headers['Authorization'], 'Bearer github_pat_11ABCDEFG0123456789_abcdefghijklmnopqrstuvwxyz');
  });

  test('an odd repo or branch name is refused before anything is sent', () async {
    final f = await makeFixture();
    await f.settings.writeToken(TokenKind.phoneRead, 'github_pat_11ABCDEFG0123456789_abcdefghijklmnopqrstuvwxyz');
    for (final (repo, branch) in [('evil.example/x/../../y', 'main'), ('a/b', '../../x'), ('a/b?x=1', 'main'), ('a/b', '-x')]) {
      await f.settings.setBanksRepo(repo);
      await f.settings.setBanksBranch(branch);
      final r = await f.updater(sha: 'a').update();
      expect(r.status, UpdateStatus.failed, reason: '$repo $branch');
    }
    expect(f.requests, isEmpty);
  });

  test('the token is only ever sent to GitHub over https', () {
    const t = 'github_pat_11ABCDEFG0123456789_abcdefghijklmnopqrstuvwxyz';
    expect(BankUpdater.authHeaderFor(Uri.parse('https://api.github.com/repos/a/b/commits/main'), t), 'Bearer $t');
    expect(BankUpdater.authHeaderFor(Uri.parse('https://codeload.github.com/a/b/zip/abc'), t), 'Bearer $t');
    expect(BankUpdater.authHeaderFor(Uri.parse('http://api.github.com/repos/a/b'), t), isNull);
    expect(BankUpdater.authHeaderFor(Uri.parse('https://evil.example/repos/a/b'), t), isNull);
    expect(BankUpdater.authHeaderFor(Uri.parse('https://api.github.com.evil.example/x'), t), isNull);
    expect(BankUpdater.authHeaderFor(Uri.parse('https://api.github.com/x'), null), isNull);
  });

  test('autoUpdateIfDue only runs once a day', () async {
    final f = await makeFixture();
    await f.settings.setLastUpdateCheck(DateTime.utc(2026, 11, 29, 1));
    expect(await f.updater(sha: 'a').autoUpdateIfDue(), isNull);
    await f.settings.setLastUpdateCheck(DateTime.utc(2026, 11, 27));
    expect(await f.updater(sha: 'a').autoUpdateIfDue(), isNotNull);
  });
}
