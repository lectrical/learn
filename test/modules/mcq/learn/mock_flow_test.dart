import 'package:bank_format/bank_format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:lectrical_learn/core/layout.dart';
import 'package:lectrical_learn/modules/mcq/data/session_repository.dart';
import 'package:lectrical_learn/modules/mcq/engine/selection.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/app_harness.dart';
import '../../../helpers/fixture_bank.dart';

Future<String> startMock(Harness h, List<String> ids, {int limitSeconds = 600, int passMark = 50}) {
  final bank = h.banks.first;
  return h.sessions.start(
    mode: SessionMode.mock,
    bankId: bank.meta.id,
    title: 'Mock',
    picked: [for (final id in ids) Picked(bank.questionById(id)!, bank.questionById(id)!.sectionId)],
    limitSeconds: limitSeconds,
    passMarkPercent: passMark,
  );
}

Future<Harness> setUpHarness(WidgetTester tester) async {
  usePhoneScreen(tester);
  return (await tester.runAsync(Harness.create))!;
}

/// Opens Make your own and starts the custom mock.
Future<void> startCustomMock(WidgetTester tester) async {
  await tapVisible(tester, find.text('Make your own'));
  await settle(tester);
  await tester.ensureVisible(find.text('Start custom mock'));
  await settle(tester);
  await tester.tap(find.text('Start custom mock'));
}

void main() {
  testWidgets('an exam-order mock starts in book order', (tester) async {
    usePhoneScreen(tester);
    final s = syntheticBank(perSection: 3);
    final bank = Bank(
      meta: s.meta,
      sections: s.sections,
      questionsBySection: s.questionsBySection,
      folder: s.folder,
      tests: const [
        TestTemplate(
          id: 'paper',
          title: 'Exam paper',
          timeLimitMinutes: 30,
          passMarkPercent: 60,
          sections: [TestSection(sectionId: 'a', count: 6), TestSection(sectionId: 'b', count: 3)],
          order: TestOrder.exam,
          mixFrom: 'b',
        ),
      ],
    );
    final h = (await tester.runAsync(() => Harness.create(banks: [bank])))!;
    await tester.pumpWidget(h.app('/mcq/bank/synthetic/mock'));
    await settle(tester);
    await tapVisible(tester, find.text('Start'));
    await settle(tester);
    final v = (await tester.runAsync(() => h.sessions.findOpen(SessionMode.mock)))!;
    final ids = v.items.map((i) => i.questionId).toList();
    final inBook = [for (final q in bank.allQuestions) q.id];
    expect(ids.take(6), inBook.take(6));
    expect(ids.skip(6).toSet(), inBook.skip(6).toSet());
    await unmount(tester);
  });

  testWidgets('mock hides hints and feedback', (tester) async {
    final h = await setUpHarness(tester);
    final id = await tester.runAsync(() => startMock(h, ['q-7f3a2c9e', 'q-aa11bb22']));
    await tester.pumpWidget(h.app('/mcq/session/$id'));
    await settle(tester);
    expect(find.text('Hint'), findsNothing);
    await tapVisible(tester, find.text('0.4${nbsp}s'));
    await settle(tester);
    expect(find.text('Selected'), findsOneWidget);
    expect(find.text('Correct'), findsNothing);
    expect(find.text('Your answer'), findsNothing);
    expect(find.textContaining('Table 41.1 sets'), findsNothing);
  });

  testWidgets('starting over a paused mock still discards it', (tester) async {
    final h = await setUpHarness(tester);
    final id = await tester.runAsync(() async {
      final id = await startMock(h, ['q-7f3a2c9e']);
      await h.sessions.pause(id);
      return id;
    });
    await tester.pumpWidget(h.app('/mcq/bank/bs7671/mock'));
    await settle(tester);
    await startCustomMock(tester);
    await settle(tester);
    expect(find.text('You have a paused mock test. Discard it and start a new one?'), findsOneWidget);
    await tester.tap(find.text('Discard'));
    await settle(tester);
    final rows = (await tester.runAsync(() => h.db.select(h.db.sessions).get()))!;
    expect(rows.map((s) => s.id), isNot(contains(id)));
    await unmount(tester);
  });

  testWidgets('mock setup chooses the answer order, and the mock follows it', (tester) async {
    final h = await setUpHarness(tester);
    await tester.pumpWidget(h.app('/mcq/bank/bs7671/mock'));
    await settle(tester);
    expect(find.text('Answer order'), findsOneWidget);
    await tapVisible(tester, find.text('Shuffled'));
    await settle(tester);
    expect(h.settings.shuffleAnswers, isTrue);
    await startCustomMock(tester);
    await settle(tester);
    final v = (await tester.runAsync(() => h.sessions.findOpen(SessionMode.mock)))!;
    final bank = h.banks.first;
    String written(int i) => bank.questionById(v.items[i].questionId)!.answers.map((a) => a.text).join('|');
    expect([for (var i = 0; i < v.items.length; i++) v.snapshots[i].answers.join('|') != written(i)], contains(true));
    await unmount(tester);
  });

  testWidgets('mock fits a narrow phone', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = (await tester.runAsync(Harness.create))!;
    final id = await tester.runAsync(() => startMock(h, ['q-7f3a2c9e', 'q-aa11bb22']));
    await tester.pumpWidget(h.app('/mcq/session/$id'));
    await settle(tester);
    await tapVisible(tester, find.text('0.4${nbsp}s'));
    await settle(tester);
    expect(find.text('Selected'), findsOneWidget);
    expect(find.bySemanticsLabel('All questions'), findsOneWidget);
  });

  testWidgets('a flagged question shows a filled flag button, not just a colour', (tester) async {
    final h = await setUpHarness(tester);
    final id = await tester.runAsync(() => startMock(h, ['q-7f3a2c9e', 'q-aa11bb22']));
    await tester.pumpWidget(h.app('/mcq/session/$id'));
    await settle(tester);
    FButton flagButton() => tester.widget<FButton>(find.ancestor(of: find.byIcon(FLucideIcons.flag), matching: find.byType(FButton)));
    expect(flagButton().variant, FButtonVariant.ghost);
    await tester.tap(find.bySemanticsLabel('Flag'));
    await settle(tester);
    expect(flagButton().variant, FButtonVariant.secondary);
    expect(find.bySemanticsLabel('Unflag'), findsOneWidget);
  });

  testWidgets('pause then resume shows the question you were on', (tester) async {
    final h = await setUpHarness(tester);
    final id = await tester.runAsync(() => startMock(h, ['q-7f3a2c9e', 'q-aa11bb22', 'q-cc33dd44']));
    final view = (await tester.runAsync(() => h.sessions.load(id!)))!;
    await tester.pumpWidget(h.app('/mcq/session/$id'));
    await settle(tester);
    await tapVisible(tester, find.text('Next'));
    await settle(tester);
    await tapVisible(tester, find.text('Next'));
    await settle(tester);
    expect(find.text('3 of 3'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Pause'));
    await settle(tester);
    await tapVisible(tester, find.text('Resume'));
    await settle(tester);
    expect(find.text('3 of 3'), findsOneWidget);
    expect(find.text(keepUnitsTogether(view.snapshots[2].question)), findsOneWidget);
    expect(find.text(keepUnitsTogether(view.snapshots[0].question)), findsNothing);
  });

  testWidgets('grid jumps to question', (tester) async {
    final h = await setUpHarness(tester);
    final id = await tester.runAsync(() => startMock(h, ['q-7f3a2c9e', 'q-aa11bb22', 'q-cc33dd44']));
    await tester.pumpWidget(h.app('/mcq/session/$id'));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('All questions'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('grid-3')));
    await settle(tester);
    expect(find.text('3 of 3'), findsOneWidget);
  });

  testWidgets('submit dialog counts unanswered and flagged', (tester) async {
    final h = await setUpHarness(tester);
    final id = await tester.runAsync(() => startMock(h, ['q-7f3a2c9e', 'q-aa11bb22']));
    await tester.pumpWidget(h.app('/mcq/session/$id'));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Flag'));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Submit test'));
    await settle(tester);
    expect(find.text('2 unanswered, 1 flagged.'), findsOneWidget);
  });

  testWidgets('time up auto-submits', (tester) async {
    final h = await setUpHarness(tester);
    final id = await tester.runAsync(() => startMock(h, ['q-7f3a2c9e', 'q-aa11bb22'], limitSeconds: 60));
    await tester.pumpWidget(h.app('/mcq/session/$id'));
    await settle(tester);
    h.clock.advance(const Duration(minutes: 2));
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    expect(find.text("Time's up"), findsOneWidget);
    expect(find.text('0 right · 0 wrong · 2 not answered'), findsOneWidget);
  });

  testWidgets('pass mark inclusive on results', (tester) async {
    final h = await setUpHarness(tester);
    final id = await tester.runAsync(() => startMock(h, ['q-7f3a2c9e', 'q-aa11bb22'], passMark: 50));
    await tester.pumpWidget(h.app('/mcq/session/$id'));
    await settle(tester);
    await tapVisible(tester, find.text('0.4${nbsp}s'));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Submit test'));
    await settle(tester);
    await tester.tap(find.descendant(of: find.byType(FDialog), matching: find.text('Submit')));
    await settle(tester);
    expect(find.text('1 right · 0 wrong · 1 not answered'), findsOneWidget);
    expect(find.text('✓ Pass · needed 50%'), findsOneWidget);
  });

  testWidgets('mock setup lists templates with shortfall warning', (tester) async {
    final h = await setUpHarness(tester);
    await tester.pumpWidget(h.app('/mcq/bank/bs7671/mock'));
    await settle(tester);
    expect(find.text('Part 4 mock paper'), findsOneWidget);
    expect(find.textContaining('Only 3 of 25 questions available'), findsOneWidget);
    expect(find.text('Make your own'), findsOneWidget);
    await unmount(tester);
  });
}
