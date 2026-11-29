import 'dart:convert';
import 'dart:io';

import 'package:bank_format/bank_format.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'helpers.dart';

/// Copies the good fixture repo into a temp folder and returns its path.
String copyFixture() {
  final dir = Directory.systemTemp.createTempSync('bank_format_test_');
  fixtureFiles().forEach((rel, bytes) {
    final f = File(p.joinAll([dir.path, ...rel.split('/')]));
    f.parent.createSync(recursive: true);
    f.writeAsBytesSync(bytes);
  });
  addTearDown(() => dir.deleteSync(recursive: true));
  return dir.path;
}

void writeSection(String repo, String text) =>
    File(p.join(repo, 'banks', 'bs7671', 'sections', 'part-6-inspection-testing.yaml')).writeAsStringSync(text);

void main() {
  test('cli exits 0 and prints a summary for a good repo', () async {
    final repo = copyFixture();
    final r = await Process.run(
      'dart',
      ['run', 'bin/validate.dart', repo],
      runInShell: true,
      stdoutEncoding: utf8,
      stderrEncoding: utf8,
    );
    expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
    expect(r.stdout, contains('1 bank(s), 4 question(s), 0 problem(s)'));
  });

  test('cli exits 1 and prints file:line', () async {
    final repo = copyFixture();
    writeSection(repo, 'section: part-6\nquestions:\n  - id: q-cc33dd44\n    question: Q?\n    answers: [a, b]\n');
    final r = await Process.run(
      'dart',
      ['run', 'bin/validate.dart', repo],
      runInShell: true,
      stdoutEncoding: utf8,
      stderrEncoding: utf8,
    );
    expect(r.exitCode, 1);
    expect(
      r.stdout,
      contains('banks/bs7671/sections/part-6-inspection-testing.yaml:3 — Needs exactly one correct answer (found 0)'),
    );
    expect(r.stdout, contains('1 problem(s)'));
  });

  test('fixIds adds ids and leaves existing ones', () async {
    final repo = copyFixture();
    writeSection(
      repo,
      'section: part-6\nquestions:\n  - question: New one?\n    answers: [a, {text: b, correct: true}]\n'
      '  - id: q-cc33dd44\n    question: Old one?\n    answers: [a, {text: b, correct: true}]\n',
    );
    final added = await fixIds(repo);
    expect(added, 1);
    final bank = (await loadBank(DirectorySource(repo), bankFolder)).bank!;
    final qs = bank.questionsBySection['part-6']!;
    expect(isValidQuestionId(qs[0].id), isTrue);
    expect(qs[1].id, 'q-cc33dd44');
    expect(await validateBank(DirectorySource(repo), bankFolder), isEmpty);
    // Files without missing ids are untouched.
    final untouched = File(p.join(repo, 'banks', 'bs7671', 'sections', 'part-4-ads.yaml')).readAsStringSync();
    expect(untouched, File(p.join(fixtureRoot, 'banks', 'bs7671', 'sections', 'part-4-ads.yaml')).readAsStringSync());
  });

  test('cli --fix-ids then validates clean', () async {
    final repo = copyFixture();
    writeSection(repo, 'section: part-6\nquestions:\n  - question: New?\n    answers: [a, {text: b, correct: true}]\n');
    final r = await Process.run(
      'dart',
      ['run', 'bin/validate.dart', repo, '--fix-ids'],
      runInShell: true,
      stdoutEncoding: utf8,
      stderrEncoding: utf8,
    );
    expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
    expect(r.stdout, contains('Added 1 id(s)'));
  });
}
