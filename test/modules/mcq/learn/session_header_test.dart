import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/core/app_theme.dart';
import 'package:lectrical_learn/modules/mcq/learn/widgets/answer_ring.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/app_harness.dart';
import 'mock_flow_test.dart' show startMock;
import 'practice_flow_test.dart' show startPractice;
import 'results_feedback_test.dart' show finishedMock;

const q1 = 'q-7f3a2c9e';
const q2 = 'q-aa11bb22';

Future<Harness> openSession(WidgetTester tester, Future<String> Function(Harness) start) async {
  usePhoneScreen(tester);
  final h = (await tester.runAsync(Harness.create))!;
  final id = await tester.runAsync(() => start(h));
  await tester.pumpWidget(h.app('/mcq/session/$id'));
  await settle(tester);
  return h;
}

AnswerRing headerRing(WidgetTester tester) => tester.widget<AnswerRing>(find.byType(AnswerRing));

void main() {
  testWidgets('the question screen shows a ring and 1 of 2, not a bar', (tester) async {
    await openSession(tester, (h) => startPractice(h, [q1, q2]));
    expect(find.byType(AnswerRing), findsOneWidget);
    expect(find.text('1 of 2'), findsOneWidget);
    expect(headerRing(tester).showNumber, isFalse);
    expect(headerRing(tester).size, 26);
    await unmount(tester);
  });

  testWidgets('a practice ring fills as you answer', (tester) async {
    await openSession(tester, (h) => startPractice(h, [q1, q2]));
    await tapVisible(tester, find.text('0.4${nbsp}s'));
    await settle(tester);
    expect(headerRing(tester).tally.spoken, '50% right: 1 right, 0 wrong, 1 not tried');
    expect(headerRing(tester).marked, isTrue);
    await unmount(tester);
  });

  testWidgets("a mock test's ring shows only how many are answered", (tester) async {
    await openSession(tester, (h) => startMock(h, [q1, q2]));
    await tapVisible(tester, find.text('0.4${nbsp}s'));
    await settle(tester);
    expect(headerRing(tester).marked, isFalse);
    expect(find.bySemanticsLabel(RegExp('1 of 2 answered')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('right')), findsNothing);
    await unmount(tester);
  });

  testWidgets('low time turns the strip amber, not red', (tester) async {
    await openSession(tester, (h) => startMock(h, [q1, q2], limitSeconds: 240));
    final strip = tester.widget<Container>(find.byKey(const Key('timer-strip')));
    final c = tester.element(find.byKey(const Key('timer-strip'))).colours;
    expect(strip.color, c.tint(c.flag));
    await unmount(tester);
  });

  testWidgets('plenty of time leaves the strip plain', (tester) async {
    await openSession(tester, (h) => startMock(h, [q1, q2], limitSeconds: 3600));
    final strip = tester.widget<Container>(find.byKey(const Key('timer-strip')));
    final c = tester.element(find.byKey(const Key('timer-strip'))).colours;
    expect(strip.color, c.selected);
    await unmount(tester);
  });

  testWidgets('review shows a ring and 1 of 5, not a bar', (tester) async {
    usePhoneScreen(tester);
    final (h, id) = await finishedMock(tester);
    await tester.pumpWidget(h.app('/mcq/session/$id/review'));
    await settle(tester);
    expect(find.text('1 of 5'), findsOneWidget);
    expect(headerRing(tester).tally.spoken, '60% right: 3 right, 1 wrong, 1 not tried');
    await unmount(tester);
  });

  testWidgets('review shows time taken once at the top', (tester) async {
    usePhoneScreen(tester);
    final (h, id) = await finishedMock(tester);
    await tester.pumpWidget(h.app('/mcq/session/$id/review'));
    await settle(tester);
    expect(find.textContaining('Time taken: '), findsOneWidget);
    expect(find.textContaining('Hints used'), findsNothing); // a mock test has no hints
    await tester.tap(find.text('Next'));
    await settle(tester);
    expect(find.textContaining('Time taken: '), findsOneWidget);
    await unmount(tester);
  });
}
