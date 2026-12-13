import 'package:flutter/widgets.dart' show Scrollable;
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/data/session_repository.dart';
import 'package:lectrical_learn/modules/mcq/engine/selection.dart';

import '../../../helpers/app_harness.dart';

/// The Progress page's own list (a chart lower down scrolls too).
final page = find.byType(Scrollable).first;

void main() {
  testWidgets('progress shows coverage, sections and history', (tester) async {
    usePhoneScreen(tester);
    final h = (await tester.runAsync(Harness.create))!;
    await tester.runAsync(() async {
      final bank = h.banks.first;
      final q = bank.questionById('q-7f3a2c9e')!;
      final id = await h.sessions.start(mode: SessionMode.practice, bankId: 'bs7671', title: 'Practice run', picked: [Picked(q, q.sectionId)]);
      final v = await h.sessions.load(id);
      await h.sessions.answer(v.items.single.id, v.snapshots.single.correctIndex, timeMs: 1);
      await h.sessions.finish(id);
    });
    await tester.pumpWidget(h.app('/mcq/progress'));
    await settle(tester);
    expect(find.text('1 of 4 questions answered correctly at least once'), findsOneWidget);
    expect(find.text('Sit a mock test to see your scores here.'), findsOneWidget);
    expect(find.text('Weakest sections'), findsNothing); // practice narrows by place now
    await tester.scrollUntilVisible(find.text('Automatic disconnection'), 200, scrollable: page);
    expect(find.text('Automatic disconnection'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Practice run'), 200, scrollable: page);
    expect(find.text('Practice run'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('history says when a session was ended early', (tester) async {
    usePhoneScreen(tester);
    final h = (await tester.runAsync(Harness.create))!;
    await tester.runAsync(() async {
      final bank = h.banks.first;
      final id = await h.sessions.start(
        mode: SessionMode.practice,
        bankId: 'bs7671',
        title: 'Practice run',
        picked: [for (final q in bank.allQuestions) Picked(q, q.sectionId)],
      );
      final v = await h.sessions.load(id);
      await h.sessions.answer(v.items[0].id, v.snapshots[0].correctIndex, timeMs: 1);
      await h.sessions.answer(v.items[1].id, v.snapshots[1].correctIndex == 0 ? 1 : 0, timeMs: 1);
      await h.sessions.endEarly(id);
    });
    await tester.pumpWidget(h.app('/mcq/progress'));
    await settle(tester);
    await tester.scrollUntilVisible(find.text('Practice run'), 200, scrollable: page);
    await settle(tester);
    expect(find.text('Ended early · 1 of 2 right'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('tapping a bank under Banks shown hides it, and again shows it', (tester) async {
    usePhoneScreen(tester);
    final h = (await tester.runAsync(Harness.create))!;
    await tester.pumpWidget(h.app('/mcq/settings'));
    await settle(tester);
    final bank = h.banks.first.meta;
    await tapVisible(tester, find.text(bank.title));
    await settle(tester);
    expect(h.settings.hiddenBankIds, {bank.id});
    await tapVisible(tester, find.text(bank.title));
    await settle(tester);
    expect(h.settings.hiddenBankIds, isEmpty);
    await unmount(tester);
  });

  testWidgets('settings screen shows options', (tester) async {
    usePhoneScreen(tester);
    final h = (await tester.runAsync(Harness.create))!;
    await tester.pumpWidget(h.app('/mcq/settings'));
    await settle(tester);
    // The theme list comes first, so these are further down the page.
    final page = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.text('Vibrate on answer'), 200, scrollable: page);
    await tester.scrollUntilVisible(find.text('BS 7671 Wiring Regulations'), 200, scrollable: page);
    await unmount(tester);
  });
}
