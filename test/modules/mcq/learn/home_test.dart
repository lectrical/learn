import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/data/session_repository.dart';
import 'package:lectrical_learn/modules/mcq/engine/selection.dart';
import 'package:lectrical_learn/modules/mcq/learn/widgets/answer_ring.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/app_harness.dart';
import 'practise_tab_test.dart' show answered, practiceBank;

Future<Harness> openHome(WidgetTester tester, {Future<void> Function(Harness)? seed}) async {
  usePhoneScreen(tester);
  final h = (await tester.runAsync(() => Harness.create(banks: [practiceBank()])))!;
  if (seed != null) await tester.runAsync(() => seed(h));
  await tester.pumpWidget(h.app('/mcq'));
  await settle(tester);
  return h;
}

void main() {
  testWidgets('a bank card says right, wrong and not tried, with a ring', (tester) async {
    await openHome(tester, seed: (h) => answered(h, {'e1': true, 'b1': false}));
    expect(find.text('1 right · 1 wrong · 4 not tried'), findsOneWidget);
    final ring = tester.widget<AnswerRing>(find.byType(AnswerRing));
    expect(ring.size, 56);
    expect(ring.tally.spoken, '16% right: 1 right, 1 wrong, 4 not tried');
    await unmount(tester);
  });

  testWidgets('a bank not started says so', (tester) async {
    await openHome(tester);
    expect(find.text('Not started · 6 questions'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('home has no Practise, Mock test, Review mistakes or History', (tester) async {
    await openHome(tester);
    for (final t in ['Practise', 'Mock test', 'Review mistakes', 'History']) {
      expect(find.text(t), findsNothing, reason: t);
    }
    expect(find.text('Progress'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('tapping a bank opens its Practise tab', (tester) async {
    await openHome(tester);
    await tester.tap(find.text('Not started · 6 questions'));
    await settle(tester);
    expect(find.byKey(const Key('start-practice')), findsOneWidget);
    await unmount(tester);
  });

  testWidgets("the resume card shows the session's ring and title", (tester) async {
    await openHome(
      tester,
      seed: (h) async {
        final bank = h.banks.first;
        final id = await h.sessions.start(
          mode: SessionMode.practice,
          bankId: 'b',
          title: 'Part 4 › RCD protection',
          picked: [
            for (final q in ['e1', 'b1']) Picked(bank.questionById(q)!, 's'),
          ],
        );
        final v = await h.sessions.load(id);
        await h.sessions.answer(v.items.first.id, v.snapshots.first.correctIndex, timeMs: 1000);
      },
    );
    expect(find.text('Resume practice · Question 1 of 2'), findsOneWidget);
    expect(find.text('Part 4 › RCD protection'), findsOneWidget);
    final rings = tester.widgetList<AnswerRing>(find.byType(AnswerRing)).toList();
    final resume = rings.firstWhere((r) => r.size == 34);
    expect(resume.showNumber, isFalse);
    expect(resume.tally.spoken, '50% right: 1 right, 0 wrong, 1 not tried');
    await unmount(tester);
  });
}
