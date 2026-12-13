import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:reference_books/reference_books.dart';
import 'package:test/test.dart';

import 'helpers.dart';

Future<ProcessResult> copyCheck(List<String> arguments) => Process.run(
  'dart',
  ['run', 'bin/copy_check.dart', ...arguments],
  runInShell: true,
  stdoutEncoding: utf8,
  stderrEncoding: utf8,
);

void main() {
  late String folder;
  late String bank;

  void writeQuestion(String explanation, {String find = ''}) =>
      File(p.join(bank, 'sections', 'lo4.yaml')).writeAsStringSync(
        'section: lo4-protection-for-safety\nquestions:\n'
        '  - id: q-00000001\n    question: Which widgets need a trip device?\n    answers:\n'
        '      - text: Outdoor ones\n        correct: true\n      - Indoor ones\n'
        '    explanation: $explanation\n    reference: BS 7671 Reg 411.1\n$find',
      );

  setUp(() {
    folder = tempFolder();
    File(p.join(folder, 'Book.targets.json')).writeAsStringSync(
      targetsToJson([
        const Target(TargetKind.regulation, '411.1', 'General', 'lo4-protection-for-safety', 'ads', '41', [
          'Every made-up widget installed outdoors shall be protected by a trip device.',
        ]),
      ]),
    );
    bank = p.join(folder, 'banks', 'made-up');
    Directory(p.join(bank, 'sections')).createSync(recursive: true);
    File(p.join(bank, 'bank.yaml')).writeAsStringSync(
      'id: made-up\ntitle: Made up\nsections:\n'
      '  - id: lo4-protection-for-safety\n    title: Four\n    file: sections/lo4.yaml\n',
    );
  });

  test('exits 1 and names the question when a run is copied', () async {
    writeQuestion('Every made-up widget installed outdoors shall be protected, says the book.');

    final r = await copyCheck([folder, 'Book', bank]);

    expect(r.exitCode, 1, reason: '${r.stdout}${r.stderr}');
    expect(r.stdout, contains('q-00000001: "every made up widget installed outdoors shall be protected"'));
  });

  test('checks a find note\'s reasons too', () async {
    writeQuestion(
      'Widgets outside get wet, so they need a trip device to cut the supply.',
      find:
          '    find:\n      why: Chapter 41, because every made-up widget installed outdoors shall be protected.\n'
          '      not_here: "53"\n      not_here_why: Chapter 53 picks the device, not when one is needed.\n',
    );

    final r = await copyCheck([folder, 'Book', bank]);

    expect(r.exitCode, 1, reason: '${r.stdout}${r.stderr}');
    expect(r.stdout, contains('q-00000001: "every made up widget installed outdoors shall be protected"'));
  });

  test('exits 0 when everything is in its own words', () async {
    writeQuestion('Widgets outside get wet, so they need a trip device to cut the supply.');

    final r = await copyCheck([folder, 'Book', bank]);

    expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
    expect(r.stdout, contains('No copied runs in 1 question(s)'));
  });

  test('says how to use it', () async {
    final r = await copyCheck([folder]);

    expect(r.exitCode, 64);
    expect(r.stderr, contains('Usage: copy_check'));
  });
}
