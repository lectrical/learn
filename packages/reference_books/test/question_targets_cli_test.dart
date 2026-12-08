import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:reference_books/reference_books.dart';
import 'package:test/test.dart';

import 'helpers.dart';

Future<ProcessResult> questionTargets(List<String> arguments) => Process.run(
  'dart',
  ['run', 'bin/question_targets.dart', ...arguments],
  runInShell: true,
  stdoutEncoding: utf8,
  stderrEncoding: utf8,
);

void main() {
  late String folder;
  late String topics;

  setUp(() {
    folder = tempFolder();
    final regs = Directory(p.join(folder, 'Book.regs'))..createSync();
    File(p.join(regs.path, '41.md')).writeAsStringSync(
      '# Chapter 41\n\n## 411.1 General  (page 1)\nMade-up rule one.\n\n## 411.3.3 Extra  (page 1)\nMade-up rule two.\n',
    );
    File(
      p.join(regs.path, 'part-2-definitions.md'),
    ).writeAsStringSync('# Part 2\n\n## Page 2\nWidget. A made-up thing.\n');
    File(p.join(regs.path, 'index.json')).writeAsStringSync(
      jsonEncode({
        'tables': {
          'Table 4A': {
            'title': 'Sizes',
            'pages': [3],
          },
        },
        'appendices': {
          'Appendix 4': {
            'pages': [3],
          },
        },
      }),
    );
    writePage(p.join(folder, 'Book.checked'), 3, '<!-- page 3 -->\nTable 4A made-up sizes', extension: '.md');
    topics = p.join(folder, 'topics.yaml');
    File(topics).writeAsStringSync('rcd: [411.3.3]\nads: [41]\nterms: [Part 2]\ncables: [Appendix 4]\n');
  });

  test('writes targets and batches for a made-up book', () async {
    final r = await questionTargets([folder, 'Book', '--topics', topics]);

    expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
    final targets = targetsFromJson(File(p.join(folder, 'Book.targets.json')).readAsStringSync());
    expect(
      {for (final t in targets) t.id: t.topic},
      {'411.1': 'ads', '411.3.3': 'rcd', 'Widget': 'terms', 'Table 4A': 'cables'},
    );
    expect(targets.last.text, ['Table 4A made-up sizes']);
    expect(File(p.join(folder, 'Book.batches.txt')).readAsLinesSync(), ['411.1 | 411.3.3', 'Widget', 'Table 4A']);
    expect(r.stdout, contains('4 target(s): 2 regulation(s), 1 definition(s), 1 table(s)'));
    expect(r.stdout, contains('lo4-protection-for-safety: 2'));
  });

  test('stops and names a target with no topic', () async {
    File(topics).writeAsStringSync('rcd: [411.3.3]\nterms: [Part 2]\ncables: [Appendix 4]\n');

    final r = await questionTargets([folder, 'Book', '--topics', topics]);

    expect(r.exitCode, 1);
    expect(r.stderr, contains('No topic for 411.1'));
    expect(File(p.join(folder, 'Book.targets.json')).existsSync(), isFalse);
  });

  test('says how to use it', () async {
    final r = await questionTargets([folder]);

    expect(r.exitCode, 64);
    expect(r.stderr, contains('Usage: question_targets'));
  });

  test('stops when there is no .regs folder', () async {
    final r = await questionTargets([folder, 'Other', '--topics', topics]);

    expect(r.exitCode, 1);
    expect(r.stderr, contains('No regulations in'));
  });
}
