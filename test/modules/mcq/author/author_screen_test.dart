import 'dart:io';

import 'package:bank_format/bank_format.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:lectrical_learn/core/app_theme.dart';
import 'package:lectrical_learn/core/palette.dart';
import 'package:lectrical_learn/core/widgets/area_box.dart';
import 'package:lectrical_learn/core/settings.dart';
import 'package:lectrical_learn/modules/mcq/author/bank_editor.dart';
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
  testWidgets('Back leaves the Author area for the home screen', (tester) async {
    await pumpAuthor(tester);
    await tester.tap(find.bySemanticsLabel('Back'));
    await settle(tester, rounds: 60);
    expect(find.text('Lectrical Learn'), findsOneWidget);
    expect(find.text('New bank'), findsNothing);
  });

  testWidgets('the columns are shaded apart and the editor is grouped in coloured boxes', (tester) async {
    await pumpAuthor(tester);
    // Big enough for the whole editor to be built, even in the wide test font.
    tester.view.physicalSize = const Size(1900, 2600);
    await tester.tap(find.text(part6));
    await settle(tester, rounds: 60);
    await tester.tap(find.bySemanticsLabel('New question (Ctrl+N)'));
    await settle(tester, rounds: 60);

    final colours = tester.element(find.text('New bank')).colours;
    Color shade(String pane) => tester.widget<ColoredBox>(find.byKey(Key('pane-$pane'))).color;
    expect(shade('banks'), colours.deepShade);
    expect(shade('questions'), colours.midShade);
    expect(shade('preview'), colours.midShade);

    final boxes = tester.widgetList<AreaBox>(find.byType(AreaBox)).toList();
    expect([for (final b in boxes) b.area], [Area.violet, Area.pink, Area.coral, Area.violet, Area.slate]);
    expect([for (final b in boxes) b.title], ['Question and answers', 'Help for the learner', 'Source', 'How to find it', 'Filing']);
  });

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

  group('further learning links', () {
    const part4 = 'Automatic disconnection';
    const disconnection =
        'What is the maximum disconnection time for a 230 V final circuit not exceeding 32 A in a TN system?';

    Future<List<Question>> part4Questions(WidgetTester tester, String repo) async {
      final r = await tester.runAsync(() => loadBank(DirectorySource(repo), 'banks/bs7671'));
      return r!.bank!.questionsBySection['part-4-ads']!;
    }

    /// Opens [question], in a window tall enough to show the whole editor.
    Future<void> openQuestion(WidgetTester tester, String section, String question) async {
      tester.view.physicalSize = const Size(2600, 2600);
      await settle(tester, rounds: 10);
      await tester.tap(find.text(section));
      await settle(tester, rounds: 60);
      await tester.tap(find.text(question).first);
      await settle(tester, rounds: 60);
    }

    Future<void> autosave(WidgetTester tester) async {
      await tester.pump(const Duration(seconds: 1));
      await settle(tester, rounds: 60);
    }

    testWidgets('a link is added and saved', (tester) async {
      final repo = await pumpAuthor(tester);
      await openQuestion(tester, part6, 'Which test comes first on a new installation?');
      await tapVisible(tester, find.text('Add link'));
      await settle(tester);
      await tester.enterText(find.byKey(const Key('link-title-0')), 'Continuity testing');
      await tester.enterText(find.byKey(const Key('link-url-0')), 'https://www.youtube.com/watch?v=xyz');
      await autosave(tester);
      final q = (await part6Questions(tester, repo)).first;
      const link = FurtherLink(type: 'video', title: 'Continuity testing', url: 'https://www.youtube.com/watch?v=xyz');
      expect(q.further, const [link]);
      final file = File(p.join(repo, 'banks', 'bs7671', 'sections', 'part-6-inspection-testing.yaml'));
      expect(file.readAsStringSync(), contains('further:'));
    });

    testWidgets('the type can be changed to website', (tester) async {
      final repo = await pumpAuthor(tester);
      await openQuestion(tester, part4, disconnection);
      await tapVisible(tester, find.byKey(const Key('link-type-0-website')));
      await autosave(tester);
      expect((await part4Questions(tester, repo)).first.further.first.type, 'website');
    });

    testWidgets('an http address shows the problem and is not saved', (tester) async {
      final repo = await pumpAuthor(tester);
      await openQuestion(tester, part6, 'Which test comes first on a new installation?');
      await tapVisible(tester, find.text('Add link'));
      await settle(tester);
      await tester.enterText(find.byKey(const Key('link-title-0')), 'Old site');
      await tester.enterText(find.byKey(const Key('link-url-0')), 'http://example.com');
      await autosave(tester);
      expect(find.text('Link 1: address must start with https:// and have no user name or password'), findsOneWidget);
      expect((await part6Questions(tester, repo)).first.further, isEmpty);
    });

    testWidgets('links are shown, moved and removed', (tester) async {
      final repo = await pumpAuthor(tester);
      await openQuestion(tester, part4, disconnection);
      expect(find.text('Disconnection times explained'), findsWidgets);
      await tapVisible(tester, find.byKey(const Key('link-up-1')));
      await autosave(tester);
      expect((await part4Questions(tester, repo)).first.further.map((l) => l.type), ['website', 'video']);
      await tapVisible(tester, find.byKey(const Key('remove-link-0')));
      await autosave(tester);
      expect((await part4Questions(tester, repo)).first.further.map((l) => l.type), ['video']);
    });

    testWidgets('editing something else keeps the links, in order', (tester) async {
      final repo = await pumpAuthor(tester);
      final before = (await part4Questions(tester, repo)).first.further;
      await openQuestion(tester, part4, disconnection);
      await tester.enterText(find.byKey(const Key('q-text')), 'What is the longest disconnection time allowed?');
      await autosave(tester);
      final after = (await part4Questions(tester, repo)).first;
      expect(after.question, 'What is the longest disconnection time allowed?');
      expect(after.further, before);
      expect(after.further, hasLength(2));
    });

    testWidgets('the phone preview shows further learning after answering', (tester) async {
      await pumpAuthor(tester);
      await openQuestion(tester, part4, disconnection);
      await tester.tap(find.text('Wrong'));
      await settle(tester, rounds: 60);
      // The preview is a phone-sized list: scroll it down to the answer box.
      final preview = find.byType(ListView).last;
      await tester.dragUntilVisible(find.text('Further learning (2)'), preview, const Offset(0, -200));
      expect(find.text('Further learning (2)'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2)); // let the scrollbar fade
    });

    testWidgets('shows where the reference sits', (tester) async {
      await pumpAuthor(tester);
      await openQuestion(tester, part4, disconnection);
      expect(find.text('Part 4 › Chapter 41 › Section 411'), findsOneWidget);
    });

    testWidgets('a hand-set place is shown, not a warning', (tester) async {
      final repo = await pumpAuthor(tester);
      final q = (await part4Questions(tester, repo)).first;
      await tester.runAsync(() => BankEditor(repo).saveQuestion(
            'banks/bs7671',
            q.copyWith(reference: () => 'BS 7671 Appendix 4', find: () => const FindNote(place: '411')),
          ));
      await openQuestion(tester, part4, disconnection);
      expect(find.text('Part 4 › Chapter 41 › Section 411'), findsOneWidget);
      expect(find.text("Can't read this reference"), findsNothing);
    });

    testWidgets('warns when the reference cannot be placed', (tester) async {
      await pumpAuthor(tester);
      await openQuestion(tester, part4, disconnection);
      await tester.enterText(find.byKey(const Key('q-reference')), 'BS 7671 Appendix 4');
      await settle(tester);
      expect(find.text("Can't read this reference"), findsOneWidget);
    });

    testWidgets('editing key words saves a find note', (tester) async {
      final repo = await pumpAuthor(tester);
      await openQuestion(tester, part4, disconnection);
      await tester.enterText(find.byKey(const Key('find-keys')), 'disconnection time, TN system');
      await tester.enterText(find.byKey(const Key('find-why')), 'Chapter 41 sets the times.');
      await tester.enterText(find.byKey(const Key('find-index')), 'Disconnection times');
      await autosave(tester);
      final q = (await part4Questions(tester, repo)).first;
      expect(q.find, const FindNote(keys: ['disconnection time', 'TN system'], why: 'Chapter 41 sets the times.', index: 'Disconnection times'));
      expect(q.further, hasLength(2));
    });

    testWidgets('clearing every field removes the note', (tester) async {
      final repo = await pumpAuthor(tester);
      await openQuestion(tester, part4, disconnection);
      await tester.enterText(find.byKey(const Key('find-keys')), 'TN system');
      await autosave(tester);
      expect((await part4Questions(tester, repo)).first.find, isNotNull);
      await tester.enterText(find.byKey(const Key('find-keys')), '  ');
      await autosave(tester);
      expect((await part4Questions(tester, repo)).first.find, isNull);
    });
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

  testWidgets('a paper can run like the exam, and keeps it when saved again', (tester) async {
    tester.view.physicalSize = const Size(1500, 950);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = copyRepo();
    final file = File(p.join(repo, 'banks', 'bs7671', 'tests.yaml'));
    file.writeAsStringSync('''
tests:
  - id: paper
    title: Paper
    time_limit_minutes: 30
    pass_mark_percent: 60
    sections:
      - section: part-4
        count: 1
      - section: part-6
        count: 1
''');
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
    await tester.tap(find.text('Like the exam'));
    await settle(tester);
    expect(find.text('Mixed from'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await settle(tester, rounds: 60);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    var text = file.readAsStringSync();
    expect(text, contains('order: exam'));
    expect(text, contains('mix_from: part-6'));
    await tester.enterText(find.widgetWithText(FTextField, 'Title'), 'Paper one');
    await tester.tap(find.text('Save'));
    await settle(tester, rounds: 60);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    text = file.readAsStringSync();
    expect(text, contains('title: Paper one'));
    expect(text, contains('order: exam'));
    // Removing the section it mixes from moves the mixing to one it still has.
    await tester.tap(find.bySemanticsLabel('Remove section').last);
    await settle(tester);
    await tester.tap(find.text('Save'));
    await settle(tester, rounds: 60);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    text = file.readAsStringSync();
    expect(text, contains('mix_from: part-4'));
    expect(text, isNot(contains('part-6')));
    await unmount(tester);
  });
}
