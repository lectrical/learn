import 'package:bank_format/bank_format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/data/session_repository.dart';
import 'package:lectrical_learn/modules/mcq/engine/selection.dart';
import 'package:lectrical_learn/modules/mcq/learn/mock_tab.dart';

import '../../../helpers/app_harness.dart';

TestTemplate paperOf(int minutes) => TestTemplate(
  id: 'p',
  title: 'P',
  timeLimitMinutes: minutes,
  passMarkPercent: 60,
  sections: const [TestSection(sectionId: 'a', count: 60)],
);

Future<Harness> openMockTab(WidgetTester tester, {Future<void> Function(Harness)? before}) async {
  usePhoneScreen(tester);
  final h = (await tester.runAsync(Harness.create))!;
  if (before != null) await tester.runAsync(() => before(h));
  await tester.pumpWidget(h.app('/mcq/bank/bs7671/mock'));
  await settle(tester);
  return h;
}

/// A finished sitting of the fixture bank's paper with [right] of its four questions right.
Future<void> satPaper(Harness h, {required int right}) async {
  final bank = h.banks.first;
  final t = bank.tests.single;
  final id = await h.sessions.start(
    mode: SessionMode.mock,
    bankId: bank.meta.id,
    testId: t.id,
    title: t.title,
    picked: [for (final q in bank.allQuestions) Picked(q, q.sectionId)],
    limitSeconds: t.timeLimitMinutes * 60,
    passMarkPercent: t.passMarkPercent,
  );
  final v = await h.sessions.load(id);
  for (var i = 0; i < right; i++) {
    await h.sessions.answer(v.items[i].id, v.snapshots[i].correctIndex, timeMs: 1000);
  }
  await h.sessions.finish(id);
  h.clock.advance(const Duration(minutes: 5));
}

void main() {
  test('a paper line says questions, time and pass mark', () {
    expect(paperLine(paperOf(120)), '60 questions · 2 h · pass 60%');
    expect(paperLine(paperOf(45)), '60 questions · 45 min · pass 60%');
    expect(paperLine(paperOf(90)), '60 questions · 1 h 30 min · pass 60%');
  });

  testWidgets('papers show questions, time and pass mark', (tester) async {
    await openMockTab(tester);
    expect(find.text('Practice papers'), findsOneWidget);
    expect(find.text('Part 4 mock paper'), findsOneWidget);
    expect(find.text('25 questions · 45 min · pass 60%'), findsOneWidget);
    expect(find.textContaining('Last time'), findsNothing);
    await unmount(tester);
  });

  testWidgets('a paper sat before shows how it went last time', (tester) async {
    await openMockTab(
      tester,
      before: (h) async {
        await satPaper(h, right: 1);
        await satPaper(h, right: 3);
      },
    );
    expect(find.text('Last time: 75% · passed'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('a paper failed last time says so', (tester) async {
    await openMockTab(tester, before: (h) => satPaper(h, right: 1));
    expect(find.text('Last time: 25% · failed'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('Make your own opens a sheet with the custom controls', (tester) async {
    await openMockTab(tester);
    expect(find.text('Start custom mock'), findsNothing);
    await tapVisible(tester, find.text('Make your own'));
    await settle(tester);
    for (final text in ['Questions', 'Time limit', 'Pass mark', 'Start custom mock']) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    await unmount(tester);
  });
}
