import 'package:bank_format/bank_format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:lectrical_learn/modules/mcq/data/session_repository.dart';
import 'package:lectrical_learn/modules/mcq/engine/selection.dart';
import 'package:lectrical_learn/modules/mcq/learn/widgets/answer_card.dart';
import 'package:lectrical_learn/modules/mcq/learn/widgets/question_image.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/app_harness.dart';

Future<String> startPractice(Harness h, List<String> questionIds) async {
  final bank = h.banks.first;
  return h.sessions.start(
    mode: SessionMode.practice,
    bankId: bank.meta.id,
    title: 'Practice',
    picked: [for (final id in questionIds) Picked(bank.questionById(id)!, bank.questionById(id)!.sectionId)],
  );
}

void main() {
  testWidgets('hint shown in practice and recorded', (tester) async {
    usePhoneScreen(tester);
    final h = (await tester.runAsync(Harness.create))!;
    final id = await tester.runAsync(() => startPractice(h, ['q-7f3a2c9e']));
    await tester.pumpWidget(h.app('/mcq/session/$id'));
    await settle(tester);
    expect(find.text('Look at Table 41.1.'), findsNothing);
    await tapVisible(tester, find.text('Hint'));
    await settle(tester);
    expect(find.text('Look at Table 41.1.'), findsOneWidget);
    final v = await tester.runAsync(() => h.sessions.load(id!));
    expect(v!.items.single.hintUsed, isTrue);
  });

  testWidgets('answering shows Correct label and explanation', (tester) async {
    usePhoneScreen(tester);
    final h = (await tester.runAsync(Harness.create))!;
    final id = await tester.runAsync(() => startPractice(h, ['q-7f3a2c9e', 'q-aa11bb22']));
    await tester.pumpWidget(h.app('/mcq/session/$id'));
    await settle(tester);
    expect(find.textContaining('Table 41.1 sets'), findsNothing);
    await tapVisible(tester, find.text('0.4${nbsp}s'));
    await settle(tester);
    expect(find.text('Correct'), findsOneWidget);
    expect(find.textContaining('Table 41.1 sets'), findsOneWidget);
    expect(find.text('Reg 411.3.2.2, Table 41.1'), findsOneWidget);
    expect(find.text('Hint'), findsNothing);
  });

  testWidgets('wrong answer shows Your answer and reveals correct', (tester) async {
    usePhoneScreen(tester);
    final h = (await tester.runAsync(Harness.create))!;
    final id = await tester.runAsync(() => startPractice(h, ['q-7f3a2c9e']));
    await tester.pumpWidget(h.app('/mcq/session/$id'));
    await settle(tester);
    await tapVisible(tester, find.text('5${nbsp}s'));
    await settle(tester);
    expect(find.text('Your answer'), findsOneWidget);
    expect(find.text('Correct answer'), findsOneWidget);
    expect(find.descendant(of: find.byType(AnswerCard), matching: find.byIcon(FLucideIcons.circleX)), findsOneWidget);
    expect(find.descendant(of: find.byType(AnswerCard), matching: find.byIcon(FLucideIcons.circleCheck)), findsOneWidget);
  });

  testWidgets('finishing goes to results with score', (tester) async {
    usePhoneScreen(tester);
    final h = (await tester.runAsync(Harness.create))!;
    final id = await tester.runAsync(() => startPractice(h, ['q-7f3a2c9e']));
    await tester.pumpWidget(h.app('/mcq/session/$id'));
    await settle(tester);
    await tapVisible(tester, find.text('0.4${nbsp}s'));
    await settle(tester);
    await tapVisible(tester, find.widgetWithText(FButton, 'Finish'));
    await settle(tester);
    expect(find.text('1 / 1 (100.0%)'), findsOneWidget);
  });

  testWidgets('start disabled when nothing matches', (tester) async {
    usePhoneScreen(tester);
    final h = (await tester.runAsync(Harness.create))!;
    await tester.pumpWidget(h.app('/mcq/bank/bs7671/practice?filter=bookmarked'));
    await settle(tester);
    expect(find.text('No questions match these choices'), findsOneWidget);
    final start = tester.widget<FButton>(find.widgetWithText(FButton, 'Start'));
    expect(start.onPress, isNull);
  });

  testWidgets('shortfall warning shown', (tester) async {
    usePhoneScreen(tester);
    final h = (await tester.runAsync(Harness.create))!;
    await tester.pumpWidget(h.app('/mcq/bank/bs7671/practice'));
    await settle(tester);
    // The fixture bank has 4 questions; the default count is 20.
    expect(find.text('Only 4 available — the session will have 4 questions'), findsOneWidget);
  });

  testWidgets('a bookmarked question shows a different icon, not just a colour', (tester) async {
    usePhoneScreen(tester);
    final h = (await tester.runAsync(Harness.create))!;
    final id = await tester.runAsync(() => startPractice(h, ['q-7f3a2c9e']));
    await tester.pumpWidget(h.app('/mcq/session/$id'));
    await settle(tester);
    expect(find.byIcon(FLucideIcons.bookmark), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Bookmark'));
    await settle(tester);
    expect(find.byIcon(FLucideIcons.bookmarkCheck), findsOneWidget);
    expect(find.bySemanticsLabel('Remove bookmark'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('pause then leave shows continue card on home', (tester) async {
    usePhoneScreen(tester);
    final h = (await tester.runAsync(Harness.create))!;
    final id = await tester.runAsync(() => startPractice(h, ['q-7f3a2c9e', 'q-aa11bb22']));
    await tester.pumpWidget(h.app('/mcq/session/$id'));
    await settle(tester);
    await tapVisible(tester, find.bySemanticsLabel('Pause'));
    await settle(tester);
    expect(find.text('Paused'), findsOneWidget);
    await tapVisible(tester, find.text('Leave and resume later'));
    await settle(tester);
    expect(find.textContaining('Resume practice'), findsOneWidget);
    final v = await tester.runAsync(() => h.sessions.load(id!));
    expect(v!.session.status, 'paused');
  });

  group('starting practice with one already paused', () {
    const asks = 'You have a paused practice session. End it and start a new one?';

    Future<(Harness, String)> paused(WidgetTester tester, {required bool answered}) async {
      usePhoneScreen(tester);
      final h = (await tester.runAsync(Harness.create))!;
      final id = await tester.runAsync(() async {
        final id = await startPractice(h, ['q-7f3a2c9e', 'q-aa11bb22']);
        final v = await h.sessions.load(id);
        if (answered) await h.sessions.answer(v.items.first.id, v.snapshots.first.correctIndex, timeMs: 1);
        await h.sessions.pause(id);
        return id;
      });
      await tester.pumpWidget(h.app('/mcq/bank/bs7671/practice'));
      await settle(tester);
      await tester.tap(find.byKey(const Key('start-practice')));
      await settle(tester);
      return (h, id!);
    }

    testWidgets('asks to end it, and keeps its answers', (tester) async {
      final (h, id) = await paused(tester, answered: true);
      expect(find.text('Unfinished practice session'), findsOneWidget);
      expect(find.text('$asks Your answers so far will count.'), findsOneWidget);
      expect(find.text('Keep it'), findsOneWidget);
      await tester.tap(find.text('End it'));
      await settle(tester);
      final old = (await tester.runAsync(() => h.sessions.load(id)))!;
      expect(old.session.endedEarly, isTrue);
      expect(old.items, hasLength(1));
      final open = await tester.runAsync(() => h.sessions.findOpen(SessionMode.practice));
      expect(open!.session.id, isNot(id));
      await unmount(tester);
    });

    testWidgets('says nothing about answers when there are none', (tester) async {
      final (h, id) = await paused(tester, answered: false);
      expect(find.text(asks), findsOneWidget);
      await tester.tap(find.text('Keep it'));
      await settle(tester);
      final open = await tester.runAsync(() => h.sessions.findOpen(SessionMode.practice));
      expect(open!.session.id, id);
      await unmount(tester);
    });
  });

  testWidgets('results render from snapshot after bank change', (tester) async {
    usePhoneScreen(tester);
    final h = (await tester.runAsync(Harness.create))!;
    final id = await tester.runAsync(() async {
      final sid = await startPractice(h, ['q-7f3a2c9e']);
      final v = await h.sessions.load(sid);
      await h.sessions.answer(v.items.single.id, v.snapshots.single.correctIndex, timeMs: 1);
      await h.sessions.finish(sid);
      return sid;
    });
    // The bank is updated: the question's text changes.
    final bank = h.banks.first;
    final q = bank.questionById('q-7f3a2c9e')!;
    h.banks = [
      Bank(
        meta: bank.meta,
        sections: bank.sections,
        questionsBySection: {
          ...bank.questionsBySection,
          'part-4-ads': [q.copyWith(question: 'Reworded question?'), ...bank.questionsBySection['part-4-ads']!.skip(1)],
        },
        tests: bank.tests,
        folder: bank.folder,
      ),
    ];
    await tester.pumpWidget(h.app('/mcq/session/$id/review'));
    await settle(tester);
    expect(find.textContaining('maximum disconnection time'), findsOneWidget);
    expect(find.text('Reworded question?'), findsNothing);
  });

  testWidgets('missing image shows placeholder', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: QuestionImage(path: 'images/nope.png', bankFolderPath: 'does/not/exist')),
    ));
    expect(find.byKey(const Key('image-missing')), findsOneWidget);
    expect(find.text('Image missing'), findsOneWidget);
  });
}
