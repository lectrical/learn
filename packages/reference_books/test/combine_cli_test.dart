import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'helpers.dart';

Future<ProcessResult> combine(List<String> arguments) => Process.run(
  'dart',
  ['run', 'bin/combine.dart', ...arguments],
  runInShell: true,
  stdoutEncoding: utf8,
  stderrEncoding: utf8,
);

void main() {
  test('writes combined pages, doubt lists and the page map', () async {
    final folder = tempFolder();
    final page1 = 'heading alpha bravo charlie delta echo foxtrot golf hotel india juliet kilo lima mike';
    final page2 = 'second page november oscar papa quebec romeo sierra tango uniform victor whiskey limit';
    writePage(p.join(folder, 'Main.textlayer'), 1, '$page1\nthe limit is 0.4 s');
    writePage(p.join(folder, 'Main.text'), 1, '$page1\nthe limit is 0.04 s');
    writePage(p.join(folder, 'Main.text'), 2, page2);
    writePage(p.join(folder, 'Cross.text'), 2, '$page1\nthe limit is 0.4 s');
    writePage(p.join(folder, 'Cross.text'), 3, page2);

    final r = await combine([folder, '--main', 'Main', '--cross', 'Cross', '--out', 'Book']);

    expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
    expect(r.stdout, contains('2 page(s), 2 matched with Cross, 1 doubt(s), 1 about numbers'));
    final out = p.join(folder, 'Book.combined');
    expect(File(p.join(out, 'page-001.txt')).readAsStringSync(), '$page1\nthe limit is 0.4 s\n');
    final doubts = File(p.join(out, 'page-001.doubts.txt')).readAsStringSync();
    expect(doubts, startsWith('base: layer\n'));
    expect(doubts, contains('line 2: "0.4" [number] | layer "0.4" | windows "0.04" | cross-windows "0.4"'));
    expect(File(p.join(out, 'page-002.doubts.txt')).readAsStringSync(), 'base: windows\n');
    final map = jsonDecode(File(p.join(out, 'pagemap.json')).readAsStringSync());
    expect(map['pages'], {'1': 2, '2': 3});
  });

  test('works without a cross-check copy', () async {
    final folder = tempFolder();
    writePage(p.join(folder, 'Main.text'), 1, 'only one reading');

    final r = await combine([folder, '--main', 'Main', '--out', 'Book']);

    expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
    expect(File(p.join(folder, 'Book.combined', 'page-001.txt')).readAsStringSync(), 'only one reading\n');
  });

  test('says how to use it', () async {
    final r = await combine([]);

    expect(r.exitCode, 64);
    expect(r.stderr, contains('Usage'));
  });

  test('says when there are no copies', () async {
    final r = await combine([tempFolder(), '--main', 'Missing', '--out', 'Book']);

    expect(r.exitCode, 1);
    expect(r.stderr, contains('No text copies found for Missing'));
  });
}
