import 'dart:math';

import 'package:bank_format/bank_format.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/engine/place_choices.dart';
import 'package:lectrical_learn/modules/mcq/engine/snapshot.dart';
import 'package:lectrical_learn/modules/mcq/learn/widgets/panels.dart';

import '../../../helpers/app_harness.dart';
import '../../../helpers/fixture_bank.dart';
import 'place_steps_test.dart' show startDrill, useTallPhone;

/// The placed bank with [extra] questions added to its one section.
Bank placedWith(List<Question> extra) {
  final b = placedBank();
  return Bank(
    meta: b.meta,
    sections: b.sections,
    folder: b.folder,
    tests: const [],
    book: b.book,
    guide: b.guide,
    questionsBySection: {'all': [...b.allQuestions, ...extra]},
  );
}

void main() {
  final bank = placedBank();
  final q = bank.questionById('q-50000000')!; // 411.3.3, with a find note

  testWidgets('a find note shows even when the reference cannot be placed', (tester) async {
    useTallPhone(tester);
    final odd = q.copyWith(id: 'q-5000009e', reference: () => 'BS 7671 Appendix 4');
    final h = (await tester.runAsync(() => Harness.create(banks: [placedWith([odd])])))!;
    final id = (await tester.runAsync(() => startDrill(h, ['q-5000009e'], drill: PlaceDrill.off)))!;
    await tester.pumpWidget(h.app('/mcq/session/$id'));
    await settle(tester);
    await tapVisible(tester, find.text('right'));
    await settle(tester);
    expect(find.text('How to find it'), findsOneWidget);
    expect(find.text('Key words: mobile equipment, outdoors'), findsOneWidget);
    expect(find.text('Why here: Chapter 41 says when extra protection is needed.'), findsOneWidget);
    await unmount(tester);
  });

  test('without the bank, the hint names places in words', () {
    final s = snapshotOf('placed', q, Random(1), bank: bank);
    expect(hintLadder(null, s).take(3), ['Part 4', 'Chapter 41', 'Section 411']);
  });

  test('snapshots with different steps are not equal', () {
    final a = snapshotOf('placed', q, Random(1), bank: bank, drill: PlaceDrill.chapter);
    final b = snapshotOf('placed', q, Random(1), bank: bank);
    expect(a == b, isFalse);
    expect(snapshotOf('placed', q, Random(1), bank: bank, drill: PlaceDrill.chapter), a);
  });

  testWidgets('two fast taps on the hint count as two steps', (tester) async {
    final h = (await tester.runAsync(() => Harness.create(banks: [placedBank()])))!;
    await tester.runAsync(() async {
      final id = await startDrill(h, ['q-50000001'], drill: PlaceDrill.off);
      final item = (await h.sessions.load(id)).items.single;
      await Future.wait([h.sessions.useHintStep(item.id), h.sessions.useHintStep(item.id)]);
      expect((await h.sessions.load(id)).items.single.hintSteps, 2);
    });
  });

  testWidgets('a Part 7 place among the choices asks for the chapter or section', (tester) async {
    useTallPhone(tester);
    final pool = placedBank().allQuestions.first.copyWith(id: 'q-5000009d', reference: () => 'Reg 701.411.3.3', find: () => null);
    final h = (await tester.runAsync(() => Harness.create(banks: [placedWith([pool])])))!;
    final id = (await tester.runAsync(() => startDrill(h, ['q-5000009d'])))!;
    final step = (await tester.runAsync(() => h.sessions.load(id)))!.snapshots.single.chapterStep;
    expect(step?.correct, '701', reason: 'Part 7 sections stand in as chapters');
    await tester.pumpWidget(h.app('/mcq/session/$id'));
    await settle(tester);
    expect(find.text('Which chapter or section?'), findsOneWidget);
    expect(find.text('Which chapter?'), findsNothing);
    await unmount(tester);
  });

  testWidgets('words a learner marked are still marked after a pause', (tester) async {
    useTallPhone(tester);
    final h = (await tester.runAsync(() => Harness.create(banks: [placedBank()])))!;
    final id = (await tester.runAsync(() => startDrill(h, ['q-50000000'])))!;
    await tester.pumpWidget(h.app('/mcq/session/$id'));
    await settle(tester);
    bool marked() => tester.widget<Text>(find.text('outdoors')).style?.decoration == TextDecoration.underline;
    await tapVisible(tester, find.text('outdoors'));
    await settle(tester);
    expect(marked(), isTrue);
    await unmount(tester);
    await tester.runAsync(() => h.sessions.pause(id));
    await tester.pumpWidget(h.app('/mcq/session/$id'));
    await settle(tester);
    await tapVisible(tester, find.text('Resume'));
    await settle(tester);
    expect(marked(), isTrue);
    await unmount(tester);
  });
}
