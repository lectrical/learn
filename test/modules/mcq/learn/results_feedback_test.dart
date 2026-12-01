import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/data/session_repository.dart';
import 'package:lectrical_learn/modules/mcq/engine/selection.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/app_harness.dart';
import '../../../helpers/fixture_bank.dart';

/// A finished mock: section A has questions 1–2 (right, wrong), section B has
/// 3–5 (unanswered, right, right).
Future<(Harness, String)> finishedMock(WidgetTester tester) async {
  final bank = syntheticBank(perSection: 3);
  final h = (await tester.runAsync(() => Harness.create(banks: [bank])))!;
  final id = (await tester.runAsync(() async {
    final qs = [...bank.questionsBySection['a']!.take(2), ...bank.questionsBySection['b']!.take(3)];
    final id = await h.sessions.start(
      mode: SessionMode.mock,
      bankId: bank.meta.id,
      title: 'Mock',
      picked: [for (final q in qs) Picked(q, q.sectionId)],
      limitSeconds: 600,
      passMarkPercent: 60,
    );
    final v = await h.sessions.load(id);
    int right(int i) => v.snapshots[i].correctIndex;
    int wrong(int i) => (v.snapshots[i].correctIndex + 1) % v.snapshots[i].answers.length;
    await h.sessions.answer(v.items[0].id, right(0), timeMs: 1000);
    await h.sessions.answer(v.items[1].id, wrong(1), timeMs: 1000);
    await h.sessions.answer(v.items[3].id, right(3), timeMs: 1000);
    await h.sessions.answer(v.items[4].id, right(4), timeMs: 1000);
    await h.sessions.finish(id);
    return id;
  }))!;
  return (h, id);
}

String markOf(WidgetTester tester, int n) => tester
    .widgetList<Text>(find.descendant(of: find.byKey(Key('feedback-$n')), matching: find.byType(Text)))
    .map((t) => t.data)
    .join(' ');

void main() {
  for (final (name, size) in [('phone', const Size(390, 844)), ('narrow', const Size(320, 640)), ('window', const Size(1280, 800))]) {
    testWidgets('results show question feedback by section ($name)', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final (h, id) = await finishedMock(tester);
      await tester.pumpWidget(h.app('/mcq/session/$id/results'));
      await settle(tester);
      expect(find.text('Question feedback'), findsOneWidget);
      expect(markOf(tester, 1), '1 1/1');
      expect(markOf(tester, 2), '2 0/1');
      expect(markOf(tester, 3), '3 0/1');
      expect(markOf(tester, 5), '5 1/1');
      expect(find.text('50%'), findsOneWidget);
      expect(find.text('66.7%'), findsOneWidget);
      expect(find.bySemanticsLabel('Question 2: wrong'), findsOneWidget);
      await unmount(tester);
    });
  }

  testWidgets('tapping a question opens the review there, and Next goes on from it', (tester) async {
    usePhoneScreen(tester);
    final (h, id) = await finishedMock(tester);
    await tester.pumpWidget(h.app('/mcq/session/$id/results'));
    await settle(tester);
    await tapVisible(tester, find.byKey(const Key('feedback-4')));
    await settle(tester);
    expect(find.text('Question 4 of 5'), findsOneWidget);
    expect(find.text('Question 4'), findsOneWidget);
    expect(find.text('Question 1'), findsNothing);
    await tester.tap(find.text('Next'));
    await settle(tester);
    expect(find.text('Question 5'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('review shows one question at a time', (tester) async {
    usePhoneScreen(tester);
    final (h, id) = await finishedMock(tester);
    await tester.pumpWidget(h.app('/mcq/session/$id/review'));
    await settle(tester);
    expect(find.text('Question 1 of 5'), findsOneWidget);
    expect(find.text('Question 1'), findsOneWidget);
    expect(find.text('Question 2'), findsNothing);
    await tester.tap(find.text('Next'));
    await settle(tester);
    expect(find.text('Question 2 of 5'), findsOneWidget);
    expect(find.text('Question 2'), findsOneWidget);
    expect(find.text('Your answer'), findsOneWidget);
    await tester.tap(find.text('Previous'));
    await settle(tester);
    expect(find.text('Question 1'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('review wrong steps through only the wrong ones, then Done', (tester) async {
    usePhoneScreen(tester);
    final (h, id) = await finishedMock(tester);
    await tester.pumpWidget(h.app('/mcq/session/$id/review?wrong=1'));
    await settle(tester);
    expect(find.text('Wrong answer 1 of 2'), findsOneWidget);
    expect(find.text('Question 2'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await settle(tester);
    expect(find.text('Wrong answer 2 of 2'), findsOneWidget);
    expect(find.text('Question 3'), findsOneWidget);
    expect(find.text('Not answered'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await settle(tester);
    expect(find.text('Question feedback'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('the review grid shows right and wrong and jumps to a question', (tester) async {
    usePhoneScreen(tester);
    final (h, id) = await finishedMock(tester);
    await tester.pumpWidget(h.app('/mcq/session/$id/review'));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('All questions'));
    await settle(tester);
    expect(find.bySemanticsLabel('Question 2, wrong'), findsOneWidget);
    expect(find.bySemanticsLabel('Question 3, not answered'), findsOneWidget);
    expect(find.bySemanticsLabel('Question 4, right'), findsOneWidget);
    await tester.tap(find.byKey(const Key('review-grid-4')));
    await settle(tester);
    expect(find.text('Question 4 of 5'), findsOneWidget);
    expect(find.text('Question 4'), findsOneWidget);
    await unmount(tester);
  });
}
