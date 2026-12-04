import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bank_format/bank_format.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lectrical_learn/core/settings.dart';
import 'package:lectrical_learn/modules/mcq/author/author_controller.dart';
import 'package:lectrical_learn/modules/mcq/author/bank_editor.dart';
import 'package:lectrical_learn/modules/mcq/author/csv_import.dart';
import 'package:lectrical_learn/modules/mcq/author/git_publisher.dart';
import 'package:lectrical_learn/modules/mcq/data/bank_store.dart';
import 'package:lectrical_learn/modules/mcq/data/bank_updater.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fixture_bank.dart';
import '../modules/mcq/author/bank_editor_test.dart' show copyRepo;
import '../modules/mcq/author/git_publisher_test.dart' as gp;

Future<SettingsRepository> settingsWith(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  return SettingsRepository(await SharedPreferences.getInstance(), MemorySecretStore());
}

void main() {
  group('I7: phone update never hangs or crashes', () {
    Future<BankUpdater> updaterWith(MockClient client, {Duration timeout = const Duration(seconds: 30)}) async {
      final root = Directory.systemTemp.createTempSync('i7_');
      addTearDown(() => root.deleteSync(recursive: true));
      final store = BankStore(root: () async => root, starterZip: () async => File('assets/starter_banks.zip').readAsBytesSync());
      return BankUpdater(client, store, await settingsWith({}), () => DateTime.utc(2026, 11, 29), timeout: timeout);
    }

    test('a captive-portal HTML page is reported, not thrown', () async {
      final u = await updaterWith(MockClient((_) async => http.Response('<html>Sign in to Wi-Fi</html>', 200)));
      final r = await u.update();
      expect(r.status, UpdateStatus.failed);
      expect(r.messages, ['Something went wrong while updating. Try again later.']);
    });

    test('a request that never answers times out as offline', () async {
      final u = await updaterWith(MockClient((_) => Completer<http.Response>().future), timeout: const Duration(milliseconds: 50));
      final r = await u.update();
      expect(r.status, UpdateStatus.offline);
    });
  });

  group('I9: CSV from Excel', () {
    test('a Windows-1252 file with a pound sign imports', () async {
      final repo = copyRepo();
      final file = File(p.join(repo, 'excel.csv'))
        ..writeAsBytesSync([
          ...'section,question,a,b,c,d,e,f,correct,hint,explanation,reference,tags,image\r\npart-6,What does a '.codeUnits,
          0xA3,
          ...'5 tester cost?,Cheap,Dear,,,,,a,,,,,\r\n'.codeUnits,
        ]);
      final result = await importCsvFile(BankEditor(repo), 'banks/bs7671', file.path);
      expect(result.errors, isEmpty);
      expect(result.added, 1);
      final bank = (await loadBank(DirectorySource(repo), 'banks/bs7671')).bank!;
      expect(bank.questionsBySection['part-6']!.last.question, 'What does a £5 tester cost?');
    });

    test('a broken bank.yaml gives a message instead of crashing', () async {
      final repo = copyRepo();
      File(p.join(repo, 'banks', 'bs7671', 'bank.yaml')).writeAsStringSync('id: [oops\n');
      final file = File(p.join(repo, 'x.csv'))..writeAsStringSync('section,question,a,b,c,d,e,f,correct,hint,explanation,reference,tags,image\n');
      final result = await importCsvFile(BankEditor(repo), 'banks/bs7671', file.path);
      expect(result.added, 0);
      expect(result.errors.single, startsWith('Fix the YAML error in banks/bs7671/bank.yaml'));
    });
  });

  test('I8: the author area picks up a repo that appears later (e.g. after Clone)', () async {
    final parent = Directory.systemTemp.createTempSync('i8_');
    addTearDown(() => parent.deleteSync(recursive: true));
    final repo = p.join(parent.path, 'question-banks');
    final container = ProviderContainer(overrides: [settingsProvider.overrideWithValue(await settingsWith({'localBanksPath': repo}))]);
    addTearDown(container.dispose);
    container.listen(authorControllerProvider, (_, _) {});
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(container.read(authorControllerProvider).repoMissing, isTrue);

    // Clone happens: the folder now exists.
    for (final f in Directory(fixtureRepoPath).listSync(recursive: true).whereType<File>()) {
      final target = File(p.join(repo, p.relative(f.path, from: fixtureRepoPath)));
      target.parent.createSync(recursive: true);
      f.copySync(target.path);
    }
    await container.read(authorControllerProvider.notifier).reload();
    expect(container.read(authorControllerProvider).repoMissing, isFalse);

    // Live reload now works too.
    File(p.join(repo, 'banks', 'extra', 'bank.yaml'))
      ..createSync(recursive: true)
      ..writeAsStringSync('id: extra\ntitle: Extra\nsections: []\n');
    await Future<void>.delayed(const Duration(milliseconds: 900));
    expect(container.read(authorControllerProvider).banks.map((b) => b.folder), contains('banks/extra'));
  });

  group('I6: publish checks again after bringing in online changes', () {
    setUp(() async {
      gp.root = Directory.systemTemp.createTempSync('i6_');
      gp.remote = p.join(gp.root.path, 'remote.git');
      await gp.git(['init', '-q', '--bare', '-b', 'main', gp.remote], gp.root.path);
      final seed = await gp.clone('seed');
      await gp.git(['checkout', '-q', '-b', 'main'], seed);
      for (final f in Directory(fixtureRepoPath).listSync(recursive: true).whereType<File>()) {
        final target = File(p.join(seed, p.relative(f.path, from: fixtureRepoPath)));
        target.parent.createSync(recursive: true);
        f.copySync(target.path);
      }
      await gp.git(['add', '-A'], seed);
      await gp.git(['commit', '-q', '-m', 'seed'], seed);
      await gp.git(['push', '-q', '-u', 'origin', 'main'], seed);
      gp.app = await gp.clone('app');
      gp.other = await gp.clone('other');
    });
    tearDown(() => gp.root.deleteSync(recursive: true));

    test('a broken online change is not pushed on top of', () async {
      // Someone pushes a section file with two correct answers.
      gp.sectionFile(gp.other).writeAsStringSync(
          'section: part-6\nquestions:\n  - id: q-cc33dd44\n    question: Q?\n    answers:\n      - {text: a, correct: true}\n      - {text: b, correct: true}\n');
      await gp.git(['commit', '-q', '-am', 'broken'], gp.other);
      await gp.git(['push', '-q'], gp.other);
      final remoteHead = await gp.gitOut(['rev-parse', 'main'], gp.remote);
      // The app edits a different file.
      gp.bankFile(gp.app).writeAsStringSync(gp.bankFile(gp.app).readAsStringSync().replaceFirst('licence: CC-BY-4.0', 'licence: MIT'));
      final out = await (await gp.publisher()).publish('Licence');
      expect(out.status, PublishStatus.blockedByErrors);
      expect(out.message, startsWith('The online copy has problems, so nothing was published'));
      expect(await gp.gitOut(['rev-parse', 'main'], gp.remote), remoteHead);
    });
  });

  test('a change still being saved when the author area closes does not throw', () async {
    final repo = copyRepo();
    final container = ProviderContainer(overrides: [settingsProvider.overrideWithValue(await settingsWith({'localBanksPath': repo}))]);
    container.listen(authorControllerProvider, (_, _) {});
    final controller = container.read(authorControllerProvider.notifier);
    await controller.reload();
    final saving = Completer<LoadResult>();
    final applying = controller.apply((_) => saving.future);
    container.dispose(); // e.g. the window closes mid-save
    saving.complete(await loadBank(DirectorySource(repo), 'banks/bs7671'));
    await applying;
  });

  test('I1: the author area survives a file that is not UTF-8', () async {
    final repo = copyRepo();
    File(p.join(repo, 'banks', 'bs7671', 'sections', 'part-6-inspection-testing.yaml')).writeAsBytesSync([...'section: part-6\nquestions: []\n# '.codeUnits, 0xA3]);
    final container = ProviderContainer(overrides: [settingsProvider.overrideWithValue(await settingsWith({'localBanksPath': repo}))]);
    addTearDown(container.dispose);
    container.listen(authorControllerProvider, (_, _) {});
    await container.read(authorControllerProvider.notifier).reload();
    final s = container.read(authorControllerProvider);
    expect(s.loading, isFalse);
    expect(s.banks.single.issues.map((i) => i.message), contains('File is not UTF-8 text (save it as UTF-8)'));
    expect(jsonEncode(s.repoMissing), 'false');
    // Stop the folder watcher before the temp folder is deleted (Windows locks it).
    container.dispose();
    await Future<void>.delayed(const Duration(milliseconds: 300));
  });
}
