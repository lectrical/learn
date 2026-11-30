import 'dart:io';

import 'package:bank_format/bank_format.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/core/settings.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/app_harness.dart';
import 'bank_editor_test.dart' show copyRepo;

const part6 = 'Part 6 — Inspection and testing';

Future<String> pumpAuthor(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1500, 950);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = copyRepo();
  final settings = await tester.runAsync(() async {
    SharedPreferences.setMockInitialValues({'localBanksPath': repo});
    return SettingsRepository(await SharedPreferences.getInstance(), MemorySecretStore());
  });
  await tester.pumpWidget(ProviderScope(
    overrides: [settingsProvider.overrideWithValue(settings!)],
    child: themedRouterApp(settings, '/mcq/author'),
  ));
  for (var i = 0; i < 6 && find.text('New bank').evaluate().isEmpty; i++) {
    await settle(tester, rounds: 60);
  }
  return repo;
}

Future<List<Question>> part6Questions(WidgetTester tester, String repo) async {
  final r = await tester.runAsync(() => loadBank(DirectorySource(repo), 'banks/bs7671'));
  return r!.bank!.questionsBySection['part-6']!;
}

void main() {
  testWidgets('ctrl+enter saves and opens a blank question in same section', (tester) async {
    final repo = await pumpAuthor(tester);
    await tester.tap(find.text(part6));
    await settle(tester, rounds: 60);
    await tester.tap(find.bySemanticsLabel('New question (Ctrl+N)'));
    await settle(tester, rounds: 60);
    await tester.enterText(find.byKey(const Key('q-text')), 'Which test needs the supply on?');
    await tester.enterText(find.byKey(const Key('answer-0')), 'Earth fault loop impedance');
    await tester.enterText(find.byKey(const Key('answer-1')), 'Continuity');
    await tester.tap(find.byKey(const Key('remove-answer-3')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('remove-answer-2')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('correct-0')));
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await settle(tester, rounds: 60);

    final qs = await part6Questions(tester, repo);
    expect(qs.length, 2);
    expect(qs.last.question, 'Which test needs the supply on?');
    expect(qs.last.correctAnswer.text, 'Earth fault loop impedance');
    expect(tester.widget<EditableText>(find.descendant(of: find.byKey(const Key('q-text')), matching: find.byType(EditableText))).controller.text, isEmpty);
    expect(find.text('New question in $part6'), findsOneWidget);
  });

  testWidgets('invalid question is not saved and shows message', (tester) async {
    final repo = await pumpAuthor(tester);
    await tester.tap(find.text(part6));
    await settle(tester, rounds: 60);
    await tester.tap(find.bySemanticsLabel('New question (Ctrl+N)'));
    await settle(tester, rounds: 60);
    await tester.enterText(find.byKey(const Key('q-text')), 'Half-written question');
    await tester.pump(const Duration(seconds: 1));
    await settle(tester, rounds: 60);
    expect(find.text('Not saved — fix the errors above'), findsOneWidget);
    expect(find.text('Needs exactly one correct answer (found 0)'), findsOneWidget);
    expect((await part6Questions(tester, repo)).length, 1);
  });

  testWidgets('external file change reloads list', (tester) async {
    final repo = await pumpAuthor(tester);
    await tester.tap(find.text(part6));
    await settle(tester, rounds: 60);
    await tester.runAsync(() async {
      File(p.join(repo, 'banks', 'bs7671', 'sections', 'part-6-inspection-testing.yaml')).writeAsStringSync(
        'section: part-6\nquestions:\n  - id: q-cc33dd44\n    question: Which test comes first on a new installation?\n'
        '    answers: [a, {text: b, correct: true}]\n  - id: q-0000beef\n    question: Added by an AI assistant?\n'
        '    answers: [a, {text: b, correct: true}]\n',
      );
      await Future<void>.delayed(const Duration(milliseconds: 900));
    });
    await settle(tester, rounds: 60);
    expect(find.text('Added by an AI assistant?'), findsOneWidget);
  });

  testWidgets('delete non-empty section offers move', (tester) async {
    await pumpAuthor(tester);
    await tester.tap(find.byKey(const Key('section-menu-part-6')));
    await settle(tester, rounds: 60);
    await tester.tap(find.text('Delete'));
    await settle(tester, rounds: 60);
    expect(find.text('This section still has questions'), findsOneWidget);
    expect(find.text('Move them to…'), findsOneWidget);
  });

  testWidgets('dialogs close on Escape and confirm on Enter', (tester) async {
    await pumpAuthor(tester);
    Future<void> openDeleteDialog() async {
      await tester.tap(find.byKey(const Key('section-menu-part-6')));
      await settle(tester, rounds: 60);
      await tester.tap(find.text('Delete'));
      await settle(tester, rounds: 60);
      expect(find.text('This section still has questions'), findsOneWidget);
    }

    await openDeleteDialog();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(tester, rounds: 60);
    expect(find.text('This section still has questions'), findsNothing);
    expect(find.text('Choose a section'), findsNothing);

    await openDeleteDialog();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await settle(tester, rounds: 60);
    expect(find.text('This section still has questions'), findsNothing);
    expect(find.text('Choose a section'), findsOneWidget);
  });

  testWidgets('phone preview shows the question as a learner sees it', (tester) async {
    await pumpAuthor(tester);
    await tester.tap(find.text(part6));
    await settle(tester, rounds: 60);
    await tester.tap(find.text('Which test comes first on a new installation?').first);
    await settle(tester, rounds: 60);
    await tester.tap(find.text('Wrong'));
    await settle(tester, rounds: 60);
    expect(find.text('Your answer'), findsOneWidget);
    expect(find.text('Correct answer'), findsOneWidget);
  });

  testWidgets('papers sharing an id in a hand-edited tests.yaml still open', (tester) async {
    tester.view.physicalSize = const Size(1500, 950);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = copyRepo();
    File(p.join(repo, 'banks', 'bs7671', 'tests.yaml')).writeAsStringSync(
      '''
tests:
  - id: same
    title: First paper
    time_limit_minutes: 30
    pass_mark_percent: 60
    sections: []
  - id: same
    title: Second paper
    time_limit_minutes: 30
    pass_mark_percent: 60
    sections: []
''',
    );
    final settings = (await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({'localBanksPath': repo});
      return SettingsRepository(await SharedPreferences.getInstance(), MemorySecretStore());
    }))!;
    await tester.pumpWidget(ProviderScope(
      overrides: [settingsProvider.overrideWithValue(settings)],
      child: themedRouterApp(settings, '/mcq/author/tests/bs7671'),
    ));
    for (var i = 0; i < 6 && find.text('Title').evaluate().isEmpty; i++) {
      await settle(tester, rounds: 60);
    }
    expect(tester.takeException(), isNull);
    expect(find.text('Title'), findsNWidgets(2));
  });
}
