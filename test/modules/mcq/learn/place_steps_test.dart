import 'package:bank_format/bank_format.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/data/session_repository.dart';
import 'package:lectrical_learn/modules/mcq/engine/place_choices.dart';
import 'package:lectrical_learn/modules/mcq/engine/selection.dart';
import 'package:lectrical_learn/modules/mcq/learn/widgets/answer_card.dart';
import 'package:lectrical_learn/modules/mcq/learn/widgets/key_words_step.dart';

import '../../../helpers/app_harness.dart';
import '../../../helpers/fixture_bank.dart';

/// Starts a practice (or mock) session on the placed bank's questions [ids].
Future<String> startDrill(
  Harness h,
  List<String> ids, {
  PlaceDrill drill = PlaceDrill.chapterAndSection,
  SessionMode mode = SessionMode.practice,
}) {
  final bank = h.banks.first;
  return h.sessions.start(
    mode: mode,
    bankId: bank.meta.id,
    title: 'Drill',
    picked: [for (final id in ids) Picked(bank.questionById(id)!, 'all')],
    bank: bank,
    drill: drill,
    limitSeconds: mode == SessionMode.mock ? 600 : null,
    passMarkPercent: mode == SessionMode.mock ? 50 : null,
  );
}

Future<Harness> open(
  WidgetTester tester,
  List<String> ids, {
  PlaceDrill drill = PlaceDrill.chapterAndSection,
  SessionMode mode = SessionMode.practice,
}) async {
  useTallPhone(tester);
  final h = (await tester.runAsync(() => Harness.create(banks: [placedBank()])))!;
  final id = (await tester.runAsync(() => startDrill(h, ids, drill: drill, mode: mode)))!;
  await tester.pumpWidget(h.app('/mcq/session/$id'));
  await settle(tester);
  return h;
}

/// A phone-width screen tall enough to show every step and answer at once.
void useTallPhone(WidgetTester tester) {
  usePhoneScreen(tester);
  tester.view.physicalSize = Size(tester.view.physicalSize.width, 2400 * tester.view.devicePixelRatio);
}

const withKeys = 'q-50000000'; // 411.3.3, with key words
const plain = 'q-50000001'; // 433.1.1

void main() {
  testWidgets('with the drill on, the chapter comes before the answers', (tester) async {
    await open(tester, [plain]);
    expect(find.text('Which chapter?'), findsOneWidget);
    expect(find.text('right'), findsNothing);
    await tapVisible(tester, find.textContaining('Chapter 43'));
    await settle(tester);
    expect(find.text('Which section?'), findsOneWidget);
    expect(find.text('right'), findsNothing);
    await tapVisible(tester, find.textContaining('Section 433'));
    await settle(tester);
    expect(find.text('right'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('picking the wrong chapter shows the right one', (tester) async {
    await open(tester, [plain], drill: PlaceDrill.chapter);
    await tapVisible(tester, find.textContaining('Chapter 53'));
    await settle(tester);
    expect(find.text('Your answer'), findsOneWidget);
    expect(find.text('Correct answer'), findsOneWidget);
    expect(find.text('right'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('key words are checked before the chapter', (tester) async {
    final h = await open(tester, [withKeys]);
    expect(find.text('Which chapter?'), findsNothing);
    expect(find.textContaining('Tap the words'), findsOneWidget);
    await tapVisible(tester, find.text('outdoors'));
    await settle(tester);
    await tapVisible(tester, find.text('Check'));
    await settle(tester);
    expect(find.textContaining('Key words: mobile equipment, outdoors'), findsOneWidget);
    expect(find.text('Which chapter?'), findsOneWidget);
    final v = (await tester.runAsync(() => h.sessions.findOpen(SessionMode.practice)))!;
    expect(v.items.single.keysChecked, isTrue);
    await unmount(tester);
  });

  test('key words match whatever the case', () {
    final words = 'Mobile Equipment used OUTDOORS, which RCD?'.split(' ');
    expect(keyWordIndexes(words, ['mobile equipment', 'outdoors']), {0, 1, 3});
    expect(keyWordIndexes(words, ["rcd's"]), {5});
  });

  test('key words that validate are highlighted: units, hyphens and the rest', () {
    // Words as the screen shows them: a unit stays with its number.
    final words = ['Which', '30\u00a0mA', 'RCD-protected', 'socket-outlets', 'need', 'the', "RCD's,", 'rating?'];
    for (final key in ['30 mA', 'RCD', 'socket outlets', 'protected socket-outlets']) {
      expect(containsKey(words.join(' '), key), isTrue, reason: key);
      expect(keyWordIndexes(words, [key]), isNotEmpty, reason: key);
    }
    expect(keyWordIndexes(words, ['30 mA']), {1});
    expect(keyWordIndexes(words, ['RCD']), {2, 6});
    expect(keyWordIndexes(words, ['protected socket-outlets']), {2, 3});
  });

  testWidgets('a question with no place goes straight to the answers', (tester) async {
    useTallPhone(tester);
    final b = placedBank();
    final unplaced = b.allQuestions.first.copyWith(
      id: 'q-5000009f',
      reference: () => 'BS 7671 Appendix 4',
      find: () => null,
    );
    final bank = Bank(
      meta: b.meta,
      sections: b.sections,
      folder: b.folder,
      tests: const [],
      book: b.book,
      questionsBySection: {
        'all': [...b.allQuestions, unplaced],
      },
    );
    final h = (await tester.runAsync(() => Harness.create(banks: [bank])))!;
    final id = (await tester.runAsync(() => startDrill(h, ['q-5000009f'])))!;
    await tester.pumpWidget(h.app('/mcq/session/$id'));
    await settle(tester);
    expect(find.text('Which chapter?'), findsNothing);
    expect(find.text('right'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('resuming after a pause keeps the choices and the pick', (tester) async {
    final h = await open(tester, [plain]);
    final before = (await tester.runAsync(() => h.sessions.findOpen(SessionMode.practice)))!;
    await tapVisible(tester, find.textContaining('Chapter 43'));
    await settle(tester);
    await unmount(tester);
    await tester.runAsync(() => h.sessions.pause(before.session.id));
    await tester.pumpWidget(h.app('/mcq/session/${before.session.id}'));
    await settle(tester);
    await tapVisible(tester, find.text('Resume'));
    await settle(tester);
    expect(find.text('Which section?'), findsOneWidget);
    expect(
      find.byType(AnswerCard),
      findsNWidgets(
        before.snapshots.single.sectionStep!.choices.length + before.snapshots.single.chapterStep!.choices.length,
      ),
    );
    final after = (await tester.runAsync(() => h.sessions.findOpen(SessionMode.practice)))!;
    expect(after.snapshots.single.chapterStep!.choices, before.snapshots.single.chapterStep!.choices);
    expect(after.items.single.chapterChoice, '43');
    await unmount(tester);
  });

  testWidgets('a mock test never shows the steps', (tester) async {
    await open(tester, [plain, withKeys], mode: SessionMode.mock);
    expect(find.text('Which chapter?'), findsNothing);
    expect(find.textContaining('Tap the words'), findsNothing);
    expect(find.text('right'), findsOneWidget);
    await unmount(tester);
  });
}
