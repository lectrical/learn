import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:lectrical_learn/modules/mcq/author/bank_editor.dart';
import 'package:material_ui/material_ui.dart';

import 'author_tags_screen_test.dart'
    show
        addLists,
        adsQuestion,
        answer,
        authorTest,
        bankOf,
        menu,
        openQuestion,
        part4,
        part6,
        pump,
        press,
        pumpSettings,
        save,
        tap,
        wait;
import 'bank_editor_test.dart' show folder;

const protection = 'Which Part of BS 7671 covers protection for safety?';
const firstTest = 'Which test comes first on a new installation?';

/// Labels `q-aa11bb22` (Part 4) as a draft from Claude, with another label of the owner's.
Future<void> addDraft(BankEditor e) async {
  final bank = (await e.load(folder)).bank!;
  final q = bank.questionById('q-aa11bb22')!;
  await e.saveQuestion(folder, q.copyWith(labels: ['claude-draft', 'source: A2:2022+A3:2024']));
}

void main() {
  authorTest("a topic's weight is set and saved", (tester) async {
    final repo = await pumpSettings(tester, prepare: addLists);
    await menu(tester, 'testing', 'Set weight');
    await answer(tester, '5');
    expect((await bankOf(tester, repo)).tagById('testing')!.weight, 5);
    expect(find.text('Weight 5'), findsOneWidget);
    await menu(tester, 'testing', 'Set weight');
    await answer(tester, '');
    expect((await bankOf(tester, repo)).tagById('testing')!.weight, isNull);
  });

  authorTest('a weight outside 1 to 5 is refused', (tester) async {
    final repo = await pumpSettings(tester, prepare: addLists);
    await menu(tester, 'testing', 'Set weight');
    await answer(tester, '9');
    expect(find.text('A weight is a whole number from 1 to 5'), findsOneWidget);
    expect((await bankOf(tester, repo)).tagById('testing')!.weight, isNull);
  });

  authorTest('skills have no weight to set', (tester) async {
    await pumpSettings(tester, prepare: addLists);
    await tap(tester, find.byKey(const Key('tag-menu-tables')));
    expect(find.text('Set weight'), findsNothing);
  });

  authorTest('section shares are edited and their total shown', (tester) async {
    final repo = await pumpSettings(tester);
    final sections = (await bankOf(tester, repo)).sections;
    expect(find.text('No section has a share: practice counts every question the same.'), findsOneWidget);
    await tap(tester, find.byKey(Key('share-menu-${sections.first.id}')));
    await tap(tester, find.text('Set share'));
    await answer(tester, '60');
    expect((await bankOf(tester, repo)).sections.first.share, 60);
    expect(find.text('60%'), findsOneWidget);
    for (final s in sections.skip(1)) {
      await tap(tester, find.byKey(Key('share-menu-${s.id}')));
      await tap(tester, find.text('Set share'));
      await answer(tester, '${40 ~/ (sections.length - 1)}');
    }
    expect(find.textContaining('The shares add up to 100%'), findsOneWidget);
    await tap(tester, find.byKey(Key('share-menu-${sections.first.id}')));
    await tap(tester, find.text('Set share'));
    await answer(tester, '50');
    expect(find.text('The shares add up to 90%: they must add up to 100%.'), findsOneWidget);
  });

  authorTest('shares adding up to 100 with a section left out are not followed', (tester) async {
    final repo = await pumpSettings(tester);
    final sections = (await bankOf(tester, repo)).sections;
    expect(sections.length, greaterThan(1));
    await tap(tester, find.byKey(Key('share-menu-${sections.first.id}')));
    await tap(tester, find.text('Set share'));
    await answer(tester, '100');
    expect(find.textContaining('The shares add up to 100%'), findsNothing);
    expect(
      find.text('Some sections have no share: practice ignores the shares until every section has one.'),
      findsOneWidget,
    );
  });

  authorTest('Mark checked removes claude-draft and keeps other labels', (tester) async {
    final repo = await pump(tester, '/mcq/author', prepare: addDraft);
    await openQuestion(tester, part4, protection);
    await tap(tester, find.text('Mark checked'));
    await save(tester);
    expect((await bankOf(tester, repo)).questionById('q-aa11bb22')!.labels, ['source: A2:2022+A3:2024']);
    expect(find.text('Mark checked'), findsNothing);
  });

  authorTest('a question that is not a draft has no Mark checked button', (tester) async {
    await pump(tester, '/mcq/author', prepare: addDraft);
    await openQuestion(tester, part6, firstTest);
    expect(find.text('Mark checked'), findsNothing);
  });

  authorTest('Mark checked on selected questions takes the draft label off just those', (tester) async {
    final repo = await pump(
      tester,
      '/mcq/author',
      prepare: (e) async {
        await addDraft(e);
        final q = (await e.load(folder)).bank!.questionById('q-cc33dd44')!;
        await e.saveQuestion(folder, q.copyWith(labels: ['claude-draft', 'source: A2:2022+A3:2024']));
      },
    );
    await tap(tester, find.text(part6));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.tap(find.text(firstTest).first);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await wait(tester);
    await tap(tester, find.text('Mark checked'));
    final bank = await bankOf(tester, repo);
    expect(bank.questionById('q-cc33dd44')!.labels, ['source: A2:2022+A3:2024']);
    expect(bank.questionById('q-aa11bb22')!.labels, ['claude-draft', 'source: A2:2022+A3:2024']);
    expect(find.text('1 selected'), findsNothing, reason: 'the selection is cleared afterwards');
  });

  Future<void> bankAction(WidgetTester tester, String action) async {
    await tap(tester, find.bySemanticsLabel('Bank actions').first);
    await tap(tester, find.text(action));
  }

  authorTest('Mark all drafts checked asks first, then checks every draft in the bank', (tester) async {
    final repo = await pump(
      tester,
      '/mcq/author',
      prepare: (e) async {
        await addDraft(e);
        final q = (await e.load(folder)).bank!.questionById('q-cc33dd44')!;
        await e.saveQuestion(folder, q.copyWith(labels: ['claude-draft']));
      },
    );
    await bankAction(tester, 'Mark all drafts checked');
    expect(find.text('Mark 2 drafts as checked?'), findsOneWidget);
    await press(tester, 'Cancel');
    expect((await bankOf(tester, repo)).questionById('q-aa11bb22')!.labels, contains('claude-draft'));

    await bankAction(tester, 'Mark all drafts checked');
    await press(tester, 'Mark checked');
    final bank = await bankOf(tester, repo);
    expect(bank.questionById('q-aa11bb22')!.labels, ['source: A2:2022+A3:2024']);
    expect(bank.questionById('q-cc33dd44')!.labels, isEmpty);
  });

  authorTest('Mark all drafts checked says so when there are none', (tester) async {
    await pump(tester, '/mcq/author');
    await bankAction(tester, 'Mark all drafts checked');
    expect(find.text('No unchecked drafts in this bank'), findsOneWidget);
    expect(find.byType(FDialog), findsNothing);
  });

  authorTest('the list can show only unchecked drafts', (tester) async {
    await pump(
      tester,
      '/mcq/author',
      prepare: (e) async {
        final q = (await e.load(folder)).bank!.questionById('q-7f3a2c9e')!;
        await e.saveQuestion(folder, q.copyWith(labels: ['claude-draft']));
      },
    );
    await tap(tester, find.text('Automatic disconnection').first);
    final other = find.textContaining('Which of these is NOT part of automatic disconnect');
    expect(other, findsWidgets);
    await tap(tester, find.text('Unchecked drafts'));
    expect(find.text(adsQuestion), findsWidgets);
    expect(other, findsNothing);
  });
}
