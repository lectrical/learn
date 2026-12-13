import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/data/session_repository.dart';
import 'package:lectrical_learn/modules/mcq/engine/place_choices.dart';
import 'package:lectrical_learn/modules/mcq/engine/snapshot.dart';
import 'package:lectrical_learn/modules/mcq/learn/widgets/panels.dart';

import '../../../helpers/app_harness.dart';
import '../../../helpers/fixture_bank.dart';
import 'place_steps_test.dart' show startDrill, useTallPhone;

void main() {
  final bank = placedBank();
  final q = bank.questionById('q-50000001')!; // 433.1.1, hint "Author hint 1"

  test('the ladder goes Part, chapter, section, then the author hint', () {
    final s = snapshotOf('placed', q, Random(1), bank: bank);
    expect(hintLadder(bank, s), [
      'Part 4 · Protection for safety',
      'Chapter 43 · Protection against overcurrent',
      'Section 433 · Overload',
      'Author hint 1',
    ]);
  });

  test('a question with no place keeps a single hint', () {
    final s = snapshotOf('placed', q.copyWith(reference: () => 'BS 7671 Appendix 4'), Random(1), bank: bank);
    expect(hintLadder(bank, s), ['Author hint 1']);
    final none = snapshotOf('placed', q.copyWith(reference: () => null, hint: () => null), Random(1), bank: bank);
    expect(hintLadder(bank, none), isEmpty);
  });

  test('with the drill on, the ladder skips the part and chapter', () {
    final chapter = snapshotOf('placed', q, Random(1), bank: bank, drill: PlaceDrill.chapter);
    expect(hintLadder(bank, chapter), ['Section 433 · Overload', 'Author hint 1']);
    final both = snapshotOf('placed', q, Random(1), bank: bank, drill: PlaceDrill.chapterAndSection);
    expect(hintLadder(bank, both), ['Author hint 1']);
  });

  testWidgets('each tap shows one more step, and the last is the author hint', (tester) async {
    useTallPhone(tester);
    final h = (await tester.runAsync(() => Harness.create(banks: [placedBank()])))!;
    final id = (await tester.runAsync(() => startDrill(h, ['q-50000001'], drill: PlaceDrill.off)))!;
    await tester.pumpWidget(h.app('/mcq/session/$id'));
    await settle(tester);
    expect(find.text('Part 4 · Protection for safety'), findsNothing);
    await tapVisible(tester, find.text('Where to look'));
    await settle(tester);
    expect(find.text('Part 4 · Protection for safety'), findsOneWidget);
    expect(find.text('Chapter 43 · Protection against overcurrent'), findsNothing);
    for (var i = 0; i < 3; i++) {
      await tapVisible(tester, find.text('Where to look'));
      await settle(tester);
    }
    expect(find.text('Author hint 1'), findsOneWidget);
    expect(find.text('Where to look'), findsNothing);
    final v = (await tester.runAsync(() => h.sessions.findOpen(SessionMode.practice)))!;
    expect(v.items.single.hintSteps, 4);
    expect(v.items.single.hintUsed, isTrue);
    await unmount(tester);
  });
}
