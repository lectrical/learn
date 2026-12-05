import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'helpers.dart';

Future<ProcessResult> run(String command, List<String> arguments) => Process.run(
  'dart',
  ['run', 'bin/$command.dart', ...arguments],
  runInShell: true,
  stdoutEncoding: utf8,
  stderrEncoding: utf8,
);

void main() {
  late String folder;

  setUp(() {
    folder = tempFolder();
    writePage(p.join(folder, 'Book.combined'), 1, 'limit 0.4 s');
    writePage(p.join(folder, 'Book.combined'), 2, 'rated 32 A');
    File(p.join(folder, 'Book.combined', 'page-001.doubts.txt')).writeAsStringSync('base: layer\n');
    writePage(p.join(folder, 'Book.checked'), 1, 'Limit 0.4 s', extension: '.md');
    writePage(p.join(folder, 'Book.numbers'), 1, 'Limit 0.04 s', extension: '.md');
    writePage(p.join(folder, 'Book.checked'), 2, 'Rated 32 A', extension: '.md');
  });

  test('compare_numbers writes a mismatch list for each page checked twice', () async {
    final r = await run('compare_numbers', [folder, 'Book']);

    expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
    expect(r.stdout, contains('1 page(s) compared, 1 mismatch(es) on 1 page(s)'));
    final list = File(p.join(folder, 'Book.checked', 'page-001.mismatches.txt')).readAsStringSync();
    expect(list, '"0.4" | "0.04" | Limit 0.4 s\n');
    expect(File(p.join(folder, 'Book.checked', 'page-002.mismatches.txt')).existsSync(), isFalse);
  });

  test('report writes report.md and prints the totals', () async {
    await run('compare_numbers', [folder, 'Book']);
    final r = await run('report', [folder, 'Book']);

    expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
    expect(r.stdout, contains('1 page(s) still to settle'));
    expect(File(p.join(folder, 'Book.checked', 'report.md')).readAsStringSync(), contains('| 1 | layer |'));
  });

  test('both say how to use them', () async {
    expect((await run('compare_numbers', [])).exitCode, 64);
    expect((await run('report', [])).exitCode, 64);
  });
}
