import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_harness.dart';
import 'mock_flow_test.dart' show startMock;
import 'practice_flow_test.dart' show startPractice;

const q1 = 'q-7f3a2c9e';
const q2 = 'q-aa11bb22';

/// Finishes a mock of [q1] and [q2], answering both right or both wrong.
Future<void> sitMock(Harness h, {required bool right}) async {
  final id = await startMock(h, [q1, q2], passMark: 50);
  final v = await h.sessions.load(id);
  for (var i = 0; i < v.items.length; i++) {
    final s = v.snapshots[i];
    await h.sessions.answer(v.items[i].id, right ? s.correctIndex : (s.correctIndex + 1) % s.answers.length, timeMs: 1000);
  }
  h.clock.advance(const Duration(minutes: 3));
  await h.sessions.finish(id);
  h.clock.advance(const Duration(days: 1));
}

void main() {
  testWidgets('the multiple-choice home has a History tile', (tester) async {
    usePhoneScreen(tester);
    final h = (await tester.runAsync(Harness.create))!;
    await tester.pumpWidget(h.app('/mcq'));
    await settle(tester);
    await tapVisible(tester, find.text('History'));
    await settle(tester);
    expect(find.text('Mock test history'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('history lists mock tests newest first, without practice', (tester) async {
    usePhoneScreen(tester);
    final h = (await tester.runAsync(Harness.create))!;
    await tester.runAsync(() async {
      await sitMock(h, right: true);
      await sitMock(h, right: false);
      final p = await startPractice(h, [q1]);
      await h.sessions.finish(p);
    });
    await tester.pumpWidget(h.app('/mcq/history'));
    await settle(tester);
    expect(find.text('Pass'), findsOneWidget);
    expect(find.text('Fail'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Fail')).dy, lessThan(tester.getTopLeft(find.text('Pass')).dy));
    expect(find.text('2 right · 0 wrong · 0 not answered'), findsOneWidget);
    expect(find.text('0 right · 2 wrong · 0 not answered'), findsOneWidget);
    expect(find.text('Practice'), findsNothing);
    await unmount(tester);
  });

  testWidgets('tapping a mock opens its results', (tester) async {
    usePhoneScreen(tester);
    final h = (await tester.runAsync(Harness.create))!;
    await tester.runAsync(() => sitMock(h, right: true));
    await tester.pumpWidget(h.app('/mcq/history'));
    await settle(tester);
    await tester.tap(find.text('Pass'));
    await settle(tester);
    expect(find.text('Question feedback'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('history says what to do when there are no mock tests yet', (tester) async {
    usePhoneScreen(tester);
    final h = (await tester.runAsync(Harness.create))!;
    await tester.pumpWidget(h.app('/mcq/history'));
    await settle(tester);
    expect(find.text('No mock tests yet. Sit one from a bank to see it here.'), findsOneWidget);
    await unmount(tester);
  });
}
