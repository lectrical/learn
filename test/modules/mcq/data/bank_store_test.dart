import 'dart:convert';
import 'dart:io';

import 'package:bank_format/bank_format.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/data/bank_store.dart';
import 'package:path/path.dart' as p;

List<int> starterZip() => File('assets/starter_banks.zip').readAsBytesSync();

Directory tempDir() {
  final d = Directory.systemTemp.createTempSync('bank_store_test_');
  addTearDown(() => d.deleteSync(recursive: true));
  return d;
}

BankStore storeIn(Directory root, {String? authorRepoPath}) => BankStore(
      root: () async => root,
      starterZip: () async => starterZip(),
      authorRepoPath: authorRepoPath,
    );

void main() {
  test('first load installs starter bank', () async {
    final root = tempDir();
    final results = await storeIn(root).load();
    expect(results.single.isValid, isTrue);
    expect(results.single.bank!.meta.id, 'sample-electrical');
    expect(File(p.join(root.path, 'banks', 'sample-electrical', 'bank.yaml')).existsSync(), isTrue);
  });

  test('second load does not re-unzip', () async {
    final root = tempDir();
    final store = storeIn(root);
    await store.load();
    final tests = File(p.join(root.path, 'banks', 'sample-electrical', 'tests.yaml'));
    tests.deleteSync();
    final results = await store.load();
    expect(tests.existsSync(), isFalse);
    expect(results.single.bank!.tests, isEmpty);
  });

  test('replaceBank swaps files', () async {
    final root = tempDir();
    final store = storeIn(root);
    await store.load();
    await store.replaceBank('banks/sample-electrical', {
      'banks/sample-electrical/bank.yaml': utf8.encode('id: sample-electrical\ntitle: Replaced\nsections: []\n'),
    });
    final results = await store.load();
    expect(results.single.bank!.meta.title, 'Replaced');
    expect(Directory(p.join(root.path, 'banks', 'sample-electrical', 'sections')).existsSync(), isFalse);
    expect(Directory(p.join(root.path, 'banks-tmp')).existsSync(), isFalse);
  });

  test('installed hashes round-trip', () async {
    final store = storeIn(tempDir());
    expect(await store.installedHashes(), isEmpty);
    await store.saveHashes({'sample-electrical': 'abc'});
    expect(await store.installedHashes(), {'sample-electrical': 'abc'});
  });

  test('author repo folder is used when it has banks', () async {
    final root = tempDir();
    final author = tempDir();
    File(p.join(author.path, 'banks', 'mine', 'bank.yaml'))
      ..createSync(recursive: true)
      ..writeAsStringSync('id: mine\ntitle: Mine\nsections: []\n');
    final results = await storeIn(root, authorRepoPath: author.path).load();
    expect(results.single.bank!.meta.id, 'mine');
    expect(Directory(p.join(root.path, 'banks')).existsSync(), isFalse);
  });

  test('invalid bank is excluded from banksProvider but listed in issues', () async {
    final root = tempDir();
    final store = storeIn(root);
    await store.load();
    File(p.join(root.path, 'banks', 'broken', 'bank.yaml'))
      ..createSync(recursive: true)
      ..writeAsStringSync('id: broken\nsections: []\n');
    final container = ProviderContainer(overrides: [bankStoreProvider.overrideWithValue(store)]);
    addTearDown(container.dispose);
    final banks = await container.read(banksProvider.future);
    expect(banks.map((b) => b.meta.id), ['sample-electrical']);
    final issues = await container.read(bankIssuesProvider.future);
    expect(issues['banks/broken']!.map((i) => i.message), contains('Missing field: title'));
    expect(issues.containsKey('banks/sample-electrical'), isFalse);
  });

  test('valid banks are plain bank_format banks', () async {
    final results = await storeIn(tempDir()).load();
    expect(results.single.bank, isA<Bank>());
  });
}
