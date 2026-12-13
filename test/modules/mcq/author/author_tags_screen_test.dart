import 'package:bank_format/bank_format.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:lectrical_learn/core/settings.dart';
import 'package:lectrical_learn/modules/mcq/author/author_controller.dart';
import 'package:lectrical_learn/modules/mcq/author/bank_editor.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/app_harness.dart';
import 'bank_editor_test.dart' show copyRepo, folder;

const adsQuestion =
    'What is the maximum disconnection time for a 230 V final circuit not exceeding 32 A in a TN system?';
const part4 = 'Part 4 — Protection for safety';
const part6 = 'Part 6 — Inspection and testing';

/// Topics Earthing and bonding (Earthing, Bonding) and Testing, skill Tables.
Future<void> addLists(BankEditor e) async {
  await e.addTag(folder, TagKind.topic, 'Earthing and bonding');
  await e.addTag(folder, TagKind.topic, 'Earthing', parentId: 'earthing-and-bonding');
  await e.addTag(folder, TagKind.topic, 'Bonding', parentId: 'earthing-and-bonding');
  await e.addTag(folder, TagKind.topic, 'Testing');
  await e.addTag(folder, TagKind.skill, 'Tables');
}

Future<String> pump(
  WidgetTester tester,
  String location, {
  Future<void> Function(BankEditor)? prepare,
  Map<String, Object> prefs = const {},
}) async {
  tester.view.physicalSize = const Size(2400, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = copyRepo();
  final settings = (await tester.runAsync(() async {
    if (prepare != null) await prepare(BankEditor(repo));
    SharedPreferences.setMockInitialValues({'localBanksPath': repo, ...prefs});
    return SettingsRepository(await SharedPreferences.getInstance(), MemorySecretStore());
  }))!;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [settingsProvider.overrideWithValue(settings)],
      child: themedRouterApp(settings, location),
    ),
  );
  final ready = find.text(location.contains('/bank/') ? 'Description' : 'New bank');
  for (var i = 0; i < 6 && ready.evaluate().isEmpty; i++) {
    await settle(tester, rounds: 60);
  }
  return repo;
}

Future<String> pumpSettings(WidgetTester tester, {Future<void> Function(BankEditor)? prepare}) =>
    pump(tester, '/mcq/author/bank/bs7671', prepare: prepare);

Future<Bank> bankOf(WidgetTester tester, String repo) async =>
    (await tester.runAsync(() => loadBank(DirectorySource(repo), folder)))!.bank!;

/// Like [settle], but with short waits: these tests do a lot of file work.
Future<void> wait(WidgetTester tester) async {
  for (var i = 0; i < 100; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1)));
    await tester.pump(const Duration(milliseconds: 20));
  }
}

/// Long enough for a change to be written and the bank read again (each file
/// takes a round).
Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await wait(tester);
}

/// Presses a button in the open dialog.
Future<void> press(WidgetTester tester, String button) =>
    tap(tester, find.descendant(of: find.byType(FDialog), matching: find.text(button)));

/// Changes the bank as bank settings would, with the editor still open.
Future<void> changeBank(WidgetTester tester, Future<LoadResult> Function(BankEditor) change) async {
  final controller = ProviderScope.containerOf(tester.element(find.byType(FScaffold).first))
      .read(authorControllerProvider.notifier);
  await tester.runAsync(() => controller.apply(change));
  await wait(tester);
}

/// A test that lets file work finish before its folder is deleted.
void authorTest(String name, Future<void> Function(WidgetTester tester) body) => testWidgets(name, (tester) async {
  await body(tester);
  await unmount(tester);
  await wait(tester);
});

/// Types into the open dialog's box, then presses [button].
Future<void> answer(WidgetTester tester, String text, {String button = 'OK'}) async {
  await tester.enterText(find.descendant(of: find.byType(FDialog), matching: find.byType(EditableText)), text);
  await press(tester, button);
}

Future<void> menu(WidgetTester tester, String tag, String action) async {
  await tap(tester, find.byKey(Key('tag-menu-$tag')));
  await tap(tester, find.text(action));
}

Future<void> openQuestion(WidgetTester tester, String section, String question) async {
  await tap(tester, find.text(section).first);
  await tap(tester, find.text(question).first);
}

/// Saves with Ctrl+S.
Future<void> save(WidgetTester tester) async {
  await tap(tester, find.text('Save (Ctrl+S)'));
}

void main() {
  authorTest('add, rename, move and delete a topic in bank settings', (tester) async {
    final repo = await pumpSettings(tester, prepare: addLists);
    await tap(tester, find.text('Add topic'));
    await answer(tester, 'Fire');
    expect((await bankOf(tester, repo)).topics.map((t) => t.id), ['earthing-and-bonding', 'testing', 'fire']);
    await menu(tester, 'fire', 'Rename');
    await answer(tester, 'Heat and fire');
    await menu(tester, 'fire', 'Move up');
    var bank = await bankOf(tester, repo);
    expect(bank.topics.map((t) => t.id), ['earthing-and-bonding', 'fire', 'testing']);
    expect(bank.tagById('fire')!.title, 'Heat and fire');
    await menu(tester, 'fire', 'Add smaller topic');
    await answer(tester, 'Hot surfaces');
    expect((await bankOf(tester, repo)).tagById('fire')!.children.single.id, 'hot-surfaces');
    await menu(tester, 'bonding', 'Move up');
    expect((await bankOf(tester, repo)).topics.first.children.map((t) => t.id), ['bonding', 'earthing']);
    await menu(tester, 'hot-surfaces', 'Delete');
    expect(find.text('Delete "Hot surfaces"?'), findsOneWidget);
    expect(find.textContaining('taken off'), findsNothing);
    await press(tester, 'Delete');
    expect((await bankOf(tester, repo)).tagById('hot-surfaces'), isNull);
  });

  authorTest('add and delete a skill', (tester) async {
    final repo = await pumpSettings(tester, prepare: addLists);
    await tap(tester, find.text('Add skill'));
    await answer(tester, 'Formulas');
    expect((await bankOf(tester, repo)).skills.map((t) => t.id), ['tables', 'formulas']);
    await menu(tester, 'tables', 'Delete');
    await press(tester, 'Delete');
    expect((await bankOf(tester, repo)).skills.map((t) => t.id), ['formulas']);
  });

  authorTest('a skill has no smaller ones, nor does a smaller topic', (tester) async {
    await pumpSettings(tester, prepare: addLists);
    for (final id in ['tables', 'bonding']) {
      await tap(tester, find.byKey(Key('tag-menu-$id')));
      expect(find.text('Rename'), findsOneWidget);
      expect(find.text('Add smaller topic'), findsNothing);
      await tester.tapAt(const Offset(5, 5));
      await settle(tester, rounds: 40);
    }
  });

  authorTest('deleting a used topic says how many questions', (tester) async {
    final repo = await pumpSettings(
      tester,
      prepare: (e) async {
        await addLists(e);
        await e.tagQuestions(folder, {'q-7f3a2c9e', 'q-aa11bb22', 'q-1b2c3d4e'}, 'bonding');
        await e.tagQuestions(folder, {'q-cc33dd44'}, 'testing');
      },
    );
    expect(find.text('3 questions'), findsNWidgets(2)); // Bonding and the topic it is in
    await menu(tester, 'testing', 'Delete');
    expect(find.text('It will be taken off 1 question.'), findsOneWidget);
    await press(tester, 'Cancel');
    await menu(tester, 'bonding', 'Delete');
    expect(find.text('Delete "Bonding"?'), findsOneWidget);
    expect(find.text('It will be taken off 3 questions.'), findsOneWidget);
    await press(tester, 'Cancel');
    await menu(tester, 'earthing-and-bonding', 'Delete');
    expect(
      find.text('It will be taken off 3 questions. The smaller topics inside it will be deleted too.'),
      findsOneWidget,
    );
    await press(tester, 'Delete');
    final bank = await bankOf(tester, repo);
    expect(bank.topics.map((t) => t.id), ['testing']);
    expect(bank.questionById('q-7f3a2c9e')!.tags, isEmpty);
  });

  authorTest('the first topic on a tagged bank asks first', (tester) async {
    final repo = await pumpSettings(tester);
    await tap(tester, find.text('Add topic'));
    await answer(tester, 'Earthing');
    expect(find.text('Turn 3 old tags into labels?'), findsOneWidget);
    expect(find.text("Learners won't see labels. Nothing is lost."), findsOneWidget);
    await press(tester, 'Cancel');
    var bank = await bankOf(tester, repo);
    expect(bank.hasTagLists, isFalse);
    expect(bank.questionById('q-cc33dd44')!.tags, ['testing']);
    await tap(tester, find.text('Add topic'));
    await answer(tester, 'Earthing');
    await press(tester, 'Turn into labels');
    bank = await bankOf(tester, repo);
    expect(bank.topics.single.title, 'Earthing');
    expect(bank.questionById('q-cc33dd44')!.labels, ['testing']);
    // The next one doesn't ask.
    await tap(tester, find.text('Add skill'));
    await answer(tester, 'Tables');
    expect((await bankOf(tester, repo)).skills.single.id, 'tables');
  });

  authorTest('saving the other details keeps the topics', (tester) async {
    final repo = await pumpSettings(tester, prepare: addLists);
    await tap(tester, find.text('Add topic'));
    await answer(tester, 'Fire');
    await tap(tester, find.text('Save'));
    expect((await bankOf(tester, repo)).topics.map((t) => t.id), ['earthing-and-bonding', 'testing', 'fire']);
  });

  authorTest('the question editor picks topics and skills and edits labels', (tester) async {
    final repo = await pump(tester, '/mcq/author', prepare: addLists);
    await openQuestion(tester, part4, 'Which Part of BS 7671 covers protection for safety?');
    await tap(tester, find.text('Add topic'));
    await tap(tester, find.text('Bonding'));
    await tap(tester, find.text('Add skill'));
    await tap(tester, find.text('Tables'));
    await tester.enterText(find.byKey(const Key('labels')), 'paper-q16, check');
    await save(tester);
    var q = (await bankOf(tester, repo)).questionById('q-aa11bb22')!;
    expect(q.tags, ['bonding', 'tables']);
    expect(q.labels, ['paper-q16', 'check']);
    await tap(tester, find.bySemanticsLabel('Remove Bonding'));
    await save(tester);
    q = (await bankOf(tester, repo)).questionById('q-aa11bb22')!;
    expect(q.tags, ['tables']);
  });

  authorTest('a bank with no lists keeps the comma box', (tester) async {
    final repo = await pump(tester, '/mcq/author');
    await openQuestion(tester, part6, 'Which test comes first on a new installation?');
    expect(find.text('Add topic'), findsNothing);
    await tester.enterText(find.byKey(const Key('tags')), 'testing, New Tag');
    await save(tester);
    expect((await bankOf(tester, repo)).questionById('q-cc33dd44')!.tags, ['testing', 'new-tag']);
  });

  authorTest('a big topic with smaller ones cannot be picked', (tester) async {
    final repo = await pump(tester, '/mcq/author', prepare: addLists);
    await openQuestion(tester, part4, 'Which Part of BS 7671 covers protection for safety?');
    await tap(tester, find.text('Add topic'));
    await tester.tap(find.text('Earthing and bonding'), warnIfMissed: false);
    await settle(tester, rounds: 40);
    expect(find.text('Bonding'), findsOneWidget); // still open
    await press(tester, 'Cancel');
    await save(tester);
    expect((await bankOf(tester, repo)).questionById('q-aa11bb22')!.tags, isEmpty);
  });

  authorTest('a tag that is not in the lists shows and can be removed', (tester) async {
    final repo = await pump(
      tester,
      '/mcq/author',
      prepare: (e) async {
        await addLists(e);
        await e.tagQuestions(folder, {'q-aa11bb22'}, 'gone');
      },
    );
    await openQuestion(tester, part4, 'Which Part of BS 7671 covers protection for safety?');
    await tap(tester, find.bySemanticsLabel('Remove gone'));
    await save(tester);
    expect((await bankOf(tester, repo)).questionById('q-aa11bb22')!.tags, isEmpty);
  });

  authorTest("an unsaved edit doesn't turn labels back into tags", (tester) async {
    final repo = await pump(tester, '/mcq/author');
    await openQuestion(tester, part6, 'Which test comes first on a new installation?');
    await tester.enterText(find.byKey(const Key('q-text')), ''); // can't be saved yet
    await changeBank(tester, (e) => e.addTag(folder, TagKind.skill, 'Tables'));
    await tester.enterText(find.byKey(const Key('q-text')), 'Which comes first?');
    await save(tester);
    final q = (await bankOf(tester, repo)).questionById('q-cc33dd44')!;
    expect(q.question, 'Which comes first?');
    expect(q.tags, isEmpty);
    expect(q.labels, ['testing']);
  });

  for (final (name, change, tags) in <(String, Future<LoadResult> Function(BankEditor), List<String>)>[
    ('deleted', (e) => e.deleteTag(folder, 'testing'), []),
    ('given a smaller topic', (e) => e.addTag(folder, TagKind.topic, 'Order', parentId: 'testing'), ['order']),
  ]) {
    authorTest('an unsaved edit follows a topic that is $name meanwhile', (tester) async {
      final repo = await pump(
        tester,
        '/mcq/author',
        prepare: (e) async {
          await addLists(e);
          await e.tagQuestions(folder, {'q-cc33dd44'}, 'testing');
        },
      );
      await openQuestion(tester, part6, 'Which test comes first on a new installation?');
      await tester.enterText(find.byKey(const Key('q-text')), ''); // can't be saved yet
      await changeBank(tester, change);
      await tester.enterText(find.byKey(const Key('q-text')), 'Which comes first?');
      await save(tester);
      final r = (await tester.runAsync(() => loadBank(DirectorySource(repo), folder)))!;
      expect(r.issues, isEmpty);
      expect(r.bank!.questionById('q-cc33dd44')!.question, 'Which comes first?');
      expect(r.bank!.questionById('q-cc33dd44')!.tags, tags);
    });
  }

  for (final (name, change, remove, problem) in <(String, Future<LoadResult> Function(BankEditor), String, String)>[
    ('deleted', (e) => e.deleteTag(folder, 'testing'), 'Remove testing', 'Unknown tag: testing'),
    (
      'given a smaller topic',
      (e) => e.addTag(folder, TagKind.topic, 'Order', parentId: 'testing'),
      'Remove Testing',
      'Tag "testing" has smaller topics: use one of those',
    ),
  ]) {
    authorTest("a topic just picked, then $name, can't be saved and says why", (tester) async {
      final repo = await pump(tester, '/mcq/author', prepare: addLists);
      await openQuestion(tester, part6, 'Which test comes first on a new installation?');
      await tester.enterText(find.byKey(const Key('q-text')), ''); // can't be saved yet
      await tap(tester, find.text('Add topic'));
      await tap(tester, find.text('Testing'));
      await changeBank(tester, change);
      await tester.enterText(find.byKey(const Key('q-text')), 'Which comes first?');
      await save(tester);
      expect(find.text(problem), findsOneWidget);
      expect((await bankOf(tester, repo)).questionById('q-cc33dd44')!.tags, isEmpty);
      await tap(tester, find.bySemanticsLabel(remove));
      await save(tester);
      expect(find.text(problem), findsNothing);
      expect((await bankOf(tester, repo)).questionById('q-cc33dd44')!.question, 'Which comes first?');
    });
  }

  authorTest('autosave keeps labels', (tester) async {
    final repo = await pump(
      tester,
      '/mcq/author',
      prepare: (e) async {
        final bank = (await e.load(folder)).bank!;
        await e.saveQuestion(folder, bank.questionById('q-aa11bb22')!.copyWith(labels: ['paper-q16']));
      },
    );
    await openQuestion(tester, part4, 'Which Part of BS 7671 covers protection for safety?');
    await tester.enterText(find.byKey(const Key('q-text')), 'Which Part covers safety?');
    await tester.pump(const Duration(seconds: 1));
    await settle(tester, rounds: 60);
    final q = (await bankOf(tester, repo)).questionById('q-aa11bb22')!;
    expect(q.question, 'Which Part covers safety?');
    expect(q.labels, ['paper-q16']);
  });

  authorTest('Tag on several questions picks from the lists', (tester) async {
    final repo = await pump(tester, '/mcq/author', prepare: addLists);
    await tap(tester, find.text(part6));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.tap(find.text('Which test comes first on a new installation?').first);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await settle(tester, rounds: 40);
    await tap(tester, find.text('Tag'));
    expect(find.text('Add a tag'), findsOneWidget);
    expect(find.text('Tables'), findsOneWidget);
    await tap(tester, find.text('Testing'));
    expect((await bankOf(tester, repo)).questionById('q-cc33dd44')!.tags, ['testing']);
  });

  authorTest('search finds topic titles, skill titles and labels', (tester) async {
    await pump(
      tester,
      '/mcq/author',
      prepare: (e) async {
        await addLists(e);
        await e.tagQuestions(folder, {'q-7f3a2c9e'}, 'bonding');
        await e.tagQuestions(folder, {'q-cc33dd44'}, 'tables');
        final bank = (await e.load(folder)).bank!;
        await e.saveQuestion(folder, bank.questionById('q-aa11bb22')!.copyWith(labels: ['paper-q16']));
      },
    );
    Future<void> search(String text) async {
      await tester.enterText(
        find.descendant(
          of: find.widgetWithText(FTextField, 'Search text, topic, skill, label or id (Ctrl+F)'),
          matching: find.byType(EditableText),
        ),
        text,
      );
      await settle(tester, rounds: 40);
    }

    const other = 'Which of these is NOT part of automatic disconnection of supply?';
    for (final (term, question) in const [
      ('Bonding', adsQuestion),
      ('earthing and b', adsQuestion),
      ('tables', 'Which test comes first on a new installation?'),
      ('paper-q16', 'Which Part of BS 7671 covers protection for safety?'),
    ]) {
      await search(term);
      expect(find.text(question), findsOneWidget, reason: term);
      expect(find.text(other), findsNothing, reason: term);
    }
  });
}
