import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'helpers.dart';

Future<ProcessResult> indexBook(List<String> arguments) => Process.run(
  'dart',
  ['run', 'bin/index_book.dart', ...arguments],
  runInShell: true,
  stdoutEncoding: utf8,
  stderrEncoding: utf8,
);

void main() {
  late String folder;

  setUp(() {
    folder = tempFolder();
    final checked = p.join(folder, 'Book.checked');
    writePage(checked, 1, '<!-- page 1, printed page 1 -->\n411.1 First\ntext\nTABLE 41.1 – Times', extension: '.md');
    writePage(checked, 2, '<!-- page 2, printed page 2 -->\n411.2 Second\nmore', extension: '.md');
    writePage(p.join(folder, 'Am.textlayer'), 9, 'CHAPTER 53\n530.3.201\nMade-up new text.\n9');
  });

  test('indexes a made-up book, with its amendment', () async {
    final r = await indexBook([folder, 'Book', '--amendment', 'Am']);

    expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
    expect(r.stdout, contains('3 regulation(s), 1 table(s), 0 figure(s), 0 appendix(es)'));
    final out = p.join(folder, 'Book.regs');
    expect(File(p.join(out, '41.md')).readAsStringSync(), contains('## 411.1 First  (page 1)\ntext\n'));
    expect(File(p.join(out, '41.md')).readAsStringSync(), isNot(contains('<!--')));
    expect(
      File(p.join(out, '53.md')).readAsStringSync(),
      contains('## 530.3.201  (page 9)  (A3:2024)\nMade-up new text.\n'),
    );
    final index = jsonDecode(File(p.join(out, 'index.json')).readAsStringSync());
    expect(index['tables']['Table 41.1']['title'], 'Times');
  });

  test('a second run removes chapter files no longer made, and nothing else', () async {
    final out = Directory(p.join(folder, 'Book.regs'))..createSync();
    File(p.join(out.path, '99.md')).writeAsStringSync('old');
    File(p.join(out.path, 'keep.txt')).writeAsStringSync('mine');

    final r = await indexBook([folder, 'Book']);

    expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
    expect(File(p.join(out.path, '99.md')).existsSync(), isFalse);
    expect(File(p.join(out.path, 'keep.txt')).existsSync(), isTrue);
    expect(File(p.join(out.path, '41.md')).existsSync(), isTrue);
  });

  test('leaves out a page the scan repeats', () async {
    final repeat = '<!-- page 3, printed page 1 -->\n411.1 First\ntext again';
    writePage(p.join(folder, 'Book.checked'), 3, repeat, extension: '.md');

    final r = await indexBook([folder, 'Book']);

    expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
    final chapter = File(p.join(folder, 'Book.regs', '41.md')).readAsStringSync();
    expect(chapter, isNot(contains('text again')));
    expect(chapter, contains('## 411.1 First  (page 1)\n'));
  });

  test('says how to use it', () async {
    expect((await indexBook([])).exitCode, 64);
  });

  test('says when there are no checked pages', () async {
    final r = await indexBook([tempFolder(), 'Book']);

    expect(r.exitCode, 1);
    expect(r.stderr, contains('No checked pages'));
  });
}
