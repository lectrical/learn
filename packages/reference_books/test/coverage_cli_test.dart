import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:reference_books/reference_books.dart';
import 'package:test/test.dart';

import 'helpers.dart';

Future<ProcessResult> coverage(List<String> arguments) => Process.run(
  'dart',
  ['run', 'bin/coverage.dart', ...arguments],
  runInShell: true,
  stdoutEncoding: utf8,
  stderrEncoding: utf8,
);

Target reg(String id, String group) =>
    Target(TargetKind.regulation, id, 'Made up', 'lo4-protection-for-safety', 'ads', group, const ['Made-up text.']);

void main() {
  late String folder;
  late String bank;

  setUp(() {
    folder = tempFolder();
    File(p.join(folder, 'Book.targets.json')).writeAsStringSync(
      targetsToJson([reg('411.1', '41'), reg('411.2', '41'), reg('421.1', '42'), reg('421.2', '42')]),
    );
    File(p.join(folder, 'Book.skipped.json')).writeAsStringSync(jsonEncode({'421.2': 'Only points elsewhere'}));
    bank = p.join(folder, 'banks', 'made-up');
    Directory(p.join(bank, 'sections')).createSync(recursive: true);
    File(p.join(bank, 'bank.yaml')).writeAsStringSync(
      'id: made-up\ntitle: Made up\nsections:\n'
      '  - id: lo4-protection-for-safety\n    title: Four\n    file: sections/lo4.yaml\n',
    );
    File(p.join(bank, 'sections', 'lo4.yaml')).writeAsStringSync(
      'section: lo4-protection-for-safety\nquestions:\n'
      '  - id: q-00000001\n    question: Q\n    answers:\n      - text: a\n        correct: true\n      - b\n'
      '    reference: BS 7671 Reg 411.1\n',
    );
  });

  test('writes the missing targets as batches', () async {
    final r = await coverage([folder, 'Book', bank]);

    expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
    expect(File(p.join(folder, 'Book.batches.txt')).readAsLinesSync(), ['411.2', '421.1']);
    expect(r.stdout, contains('lo4-protection-for-safety: 1 covered, 2 missing, 1 skipped'));
    expect(r.stdout, contains('421.2: Only points elsewhere'));
  });

  test('says how to use it', () async {
    final r = await coverage([folder]);

    expect(r.exitCode, 64);
    expect(r.stderr, contains('Usage: coverage'));
  });

  test('stops when there are no targets yet', () async {
    final r = await coverage([folder, 'Other', bank]);

    expect(r.exitCode, 1);
    expect(r.stderr, contains('run question_targets first'));
  });
}
