import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../helpers/app_harness.dart';
import '../modules/mcq/author/author_screen_test.dart' show pumpAuthor, part6, part6Questions;

const adsQ1 = 'What is the maximum disconnection time for a 230 V final circuit not exceeding 32 A in a TN system?';
const adsQ2 = 'Which of these is NOT part of automatic disconnection of supply?';

Future<void> open(WidgetTester tester, String sectionTitle, String questionText) async {
  await tester.tap(find.text(sectionTitle));
  await settle(tester, rounds: 60);
  await tester.tap(find.text(questionText).first);
  await settle(tester, rounds: 60);
}

String fileText(String repo, String section) => File(p.join(repo, 'banks', 'bs7671', 'sections', section)).readAsStringSync();

void main() {
  testWidgets('I2: an edit is kept when moving straight to another question', (tester) async {
    final repo = await pumpAuthor(tester);
    await open(tester, 'Automatic disconnection', adsQ1);
    await tester.enterText(find.byKey(const Key('q-text')), 'Edited quickly?');
    await tester.pump(const Duration(milliseconds: 100)); // well inside the 0.8 s autosave
    await tester.tap(find.text(adsQ2).first);
    await settle(tester, rounds: 60);
    expect(fileText(repo, 'part-4-ads.yaml'), contains('Edited quickly?'));
  });

  testWidgets('I2: leaving an invalid draft asks first', (tester) async {
    await pumpAuthor(tester);
    await tester.tap(find.text(part6));
    await settle(tester, rounds: 60);
    await tester.tap(find.bySemanticsLabel('New question (Ctrl+N)'));
    await settle(tester, rounds: 60);
    await tester.enterText(find.byKey(const Key('q-text')), 'Half written');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Which test comes first on a new installation?').first);
    await settle(tester, rounds: 60);
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    await settle(tester, rounds: 60);
    expect(tester.widget<EditableText>(find.descendant(of: find.byKey(const Key('q-text')), matching: find.byType(EditableText))).controller.text, 'Half written');
  });

  testWidgets('I3: typing during a save is not overwritten', (tester) async {
    final repo = await pumpAuthor(tester);
    await open(tester, part6, 'Which test comes first on a new installation?');
    await tester.enterText(find.byKey(const Key('q-text')), 'First version?');
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.enterText(find.byKey(const Key('q-text')), 'Second version?'); // typed while saving
    await settle(tester, rounds: 60);
    expect(tester.widget<EditableText>(find.descendant(of: find.byKey(const Key('q-text')), matching: find.byType(EditableText))).controller.text, 'Second version?');
    await tester.pump(const Duration(seconds: 1));
    await settle(tester, rounds: 60);
    expect((await part6Questions(tester, repo)).single.question, 'Second version?');
  });

  testWidgets('C1: saving into a broken section file shows what to fix', (tester) async {
    final repo = await pumpAuthor(tester);
    await tester.runAsync(() async => File(p.join(repo, 'banks', 'bs7671', 'sections', 'part-6-inspection-testing.yaml'))
        .writeAsStringSync('section: part-6\nquestions:\n  - id: q-cc33dd44\n     question: bad indent\n'));
    await settle(tester, rounds: 60);
    await tester.tap(find.text(part6));
    await settle(tester, rounds: 60);
    await tester.tap(find.bySemanticsLabel('New question (Ctrl+N)'));
    await settle(tester, rounds: 60);
    await tester.enterText(find.byKey(const Key('q-text')), 'New?');
    await tester.enterText(find.byKey(const Key('answer-0')), 'Yes');
    await tester.enterText(find.byKey(const Key('answer-1')), 'No');
    await tester.tap(find.byKey(const Key('remove-answer-3')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('remove-answer-2')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('correct-0')));
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await settle(tester, rounds: 60);
    expect(find.textContaining('Fix the YAML error in banks/bs7671/sections/part-6-inspection-testing.yaml'), findsOneWidget);
    expect(fileText(repo, 'part-6-inspection-testing.yaml'), contains('bad indent'));
  });
}
