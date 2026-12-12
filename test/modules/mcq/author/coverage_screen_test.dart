import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/core/widgets/area_box.dart';
import 'package:path/path.dart' as p;

import 'author_tags_screen_test.dart' show authorTest, pump, tap;

/// A made-up `.regs` folder (never the book's text) and a skip beside it. The fixture bank's
/// ADS question cites Reg 411.3.2.2, so that one is covered.
String madeUpRegs() {
  final dir = Directory.systemTemp.createTempSync('coverage_screen_test_');
  addTearDown(() => dir.deleteSync(recursive: true));
  final regs = Directory(p.join(dir.path, 'Book.regs'))..createSync();
  File(p.join(regs.path, '41.md')).writeAsStringSync(
    '# Chapter 41\n\n## 411.3.2.2 Made-up times  (page 1)\nWidgets shall switch off quickly.\n'
    '\n## 411.3.2.3 Other times  (page 1)\nGadgets shall switch off slowly.\n'
    '\n## 412.1 Pointer  (page 2)\nSee somewhere else.\n',
  );
  File(p.join(regs.path, 'index.json')).writeAsStringSync('{"tables": {}, "appendices": {}}');
  File(p.join(dir.path, 'Book.skipped.json')).writeAsStringSync(jsonEncode({'412.1': 'Only points elsewhere'}));
  return regs.path;
}

Future<void> openCoverage(WidgetTester tester) async {
  final regs = (await tester.runAsync(() async => madeUpRegs()))!;
  await pump(tester, '/mcq/author', prefs: {'regsPath': regs});
  await tap(tester, find.bySemanticsLabel('Bank actions').first);
  await tap(tester, find.text('Question coverage'));
}

void main() {
  authorTest('shows covered and missing counts by section', (tester) async {
    await openCoverage(tester);
    expect(find.text('1 covered, 1 missing, 1 skipped'), findsWidgets);
    expect(find.byType(AreaBox), findsOneWidget, reason: 'one box for each section');
  });

  authorTest('a missing target starts a question with its reference filled in', (tester) async {
    await openCoverage(tester);
    await tap(tester, find.text('Chapter 41'));
    expect(find.text('411.3.2.2 Made-up times'), findsOneWidget);
    await tap(tester, find.text('411.3.2.3 Other times'));
    expect(find.text('BS 7671 Reg 411.3.2.3'), findsOneWidget);
  });

  authorTest('skipped targets are shown with their reason', (tester) async {
    await openCoverage(tester);
    await tap(tester, find.text('Chapter 41'));
    expect(find.text('Skipped: Only points elsewhere'), findsOneWidget);
  });

  authorTest('counts find notes by chapter', (tester) async {
    await openCoverage(tester);
    // The ADS question sits in Chapter 41 and has no How to find it note yet.
    expect(find.text('0 of 1 with How to find it'), findsOneWidget);
  });
}
