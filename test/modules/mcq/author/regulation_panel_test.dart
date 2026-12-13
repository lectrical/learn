import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/author/regs_source.dart';
import 'package:path/path.dart' as p;

import 'author_tags_screen_test.dart' show authorTest, pump, tap;

const adsQuestion =
    'What is the maximum disconnection time for a 230 V final circuit not exceeding 32 A in a TN system?';

/// A made-up `.regs` folder (never the real book's text), with a `.checked` folder beside it.
String madeUpRegs() {
  final dir = Directory.systemTemp.createTempSync('regs_panel_test_');
  addTearDown(() => dir.deleteSync(recursive: true));
  final regs = Directory(p.join(dir.path, 'Book.regs'))..createSync();
  File(p.join(regs.path, '41.md')).writeAsStringSync(
    '# Chapter 41\n\n## 411.3.2.2 Made-up times  (page 1)\nWidgets shall switch off within a made-up time.\n'
    '\n## 411.3.2.3 Other times  (page 1)\nNot asked about here.\n',
  );
  File(p.join(regs.path, 'index.json')).writeAsStringSync('{"tables": {}, "appendices": {}}');
  return regs.path;
}

void main() {
  test('reads a .regs folder into targets', () async {
    final targets = await readRegsFolder(madeUpRegs());

    expect(targets!.map((t) => t.id), ['411.3.2.2', '411.3.2.3']);
  });

  test('a missing or unset folder gives nothing', () async {
    expect(await readRegsFolder(''), isNull);
    expect(await readRegsFolder(p.join(Directory.systemTemp.path, 'no-such-folder-here')), isNull);
  });

  authorTest('shows the text of the regulation the reference names', (tester) async {
    final regs = (await tester.runAsync(() async => madeUpRegs()))!;
    await pump(tester, '/mcq/author', prefs: {'regsPath': regs});
    await tap(tester, find.text('Automatic disconnection').first);
    await tap(tester, find.text(adsQuestion).first);
    expect(find.text('411.3.2.2 Made-up times'), findsOneWidget);
    expect(find.text('Widgets shall switch off within a made-up time.'), findsOneWidget);
    expect(find.text('411.3.2.3 Other times'), findsNothing);
  });

  authorTest('asks for the folder when none is set', (tester) async {
    await pump(tester, '/mcq/author');
    await tap(tester, find.text('Automatic disconnection').first);
    await tap(tester, find.text(adsQuestion).first);
    expect(
      find.text('To see the checked regulations here, choose their folder in Settings → Publishing.'),
      findsOneWidget,
    );
  });
}
