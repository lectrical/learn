import 'package:bank_format/bank_format.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/widgets.dart' show Scrollable, Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/core/widgets/area_box.dart';
import 'package:lectrical_learn/modules/mcq/data/session_repository.dart';
import 'package:lectrical_learn/modules/mcq/engine/selection.dart';
import 'package:lectrical_learn/modules/mcq/learn/practise_tab.dart';
import 'package:lectrical_learn/modules/mcq/learn/widgets/answer_ring.dart';

import '../../../helpers/app_harness.dart';
import '../../../helpers/fixture_bank.dart';
import 'finding_your_way_test.dart' show openProgress;
import 'history_screen_test.dart' show sitMock;

/// The Progress page's own list (a chart lower down scrolls too).
final page = find.byType(Scrollable).first;

/// [wide] makes room for two bank pills: the test font draws every letter 1 em wide.
Future<Harness> progressOf(
  WidgetTester tester, {
  List<Bank>? banks,
  Future<void> Function(Harness)? before,
  bool wide = false,
}) async {
  usePhoneScreen(tester);
  if (wide) tester.view.physicalSize = const Size(1800, 2340);
  final h = (await tester.runAsync(() => Harness.create(banks: banks)))!;
  if (before != null) await tester.runAsync(() => before(h));
  await tester.pumpWidget(h.app('/mcq/progress'));
  await settle(tester);
  return h;
}

/// A finished mock test in the synthetic bank (added after the fixture bank).
Future<void> sitSyntheticMock(Harness h) async {
  final q = h.banks.last.allQuestions.first;
  final id = await h.sessions.start(
    mode: SessionMode.mock,
    bankId: 'synthetic',
    title: 'Synthetic mock',
    picked: [Picked(q, q.sectionId)],
    limitSeconds: 600,
    passMarkPercent: 50,
  );
  final v = await h.sessions.load(id);
  await h.sessions.answer(v.items.single.id, v.snapshots.single.correctIndex, timeMs: 1000);
  await h.sessions.finish(id);
}

Future<void> practiseOne(Harness h) async {
  final q = h.banks.first.questionById('q-7f3a2c9e')!;
  final id = await h.sessions.start(mode: SessionMode.practice, bankId: 'bs7671', title: 'Practice run', picked: [Picked(q, q.sectionId)]);
  final v = await h.sessions.load(id);
  await h.sessions.answer(v.items.single.id, v.snapshots.single.correctIndex, timeMs: 1);
  await h.sessions.finish(id);
}

void main() {
  testWidgets("progress shows the bank's ring and words", (tester) async {
    await progressOf(tester, before: practiseOne);
    final ring = tester.widget<AnswerRing>(find.byType(AnswerRing).first);
    expect(ring.size, 56);
    expect(ring.tally.spoken, '25% right: 1 right, 0 wrong, 3 not tried');
    expect(find.text('1 right · 0 wrong · 3 not tried'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('an untried bank reads as it does on Home', (tester) async {
    await progressOf(tester);
    expect(find.text('Not started · 4 questions'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('a Part opens its chapters, and a chapter opens Practise on it', (tester) async {
    await progressOf(tester, banks: [placedBank()]);
    expect(find.text('Where in the book'), findsOneWidget);
    expect(find.text('Part 5'), findsOneWidget);
    expect(find.text('Chapter 43'), findsNothing);
    await tapVisible(tester, find.text('Part 4'));
    await settle(tester);
    expect(find.text('Part 5'), findsNothing); // nothing from another Part
    expect(find.text('Chapter 41'), findsOneWidget);
    await tapVisible(tester, find.text('‹ All Parts'));
    await settle(tester);
    expect(find.text('Part 5'), findsOneWidget);
    await tapVisible(tester, find.text('Part 4'));
    await settle(tester);
    await tapVisible(tester, find.text('Chapter 43'));
    await settle(tester);
    expect(tester.widget<PractiseTab>(find.byType(PractiseTab)).place, '43');
    await unmount(tester);
  });

  testWidgets('a bank with no places has no Where in the book', (tester) async {
    await progressOf(tester, banks: [syntheticBank()]);
    expect(find.text('Where in the book'), findsNothing);
    await unmount(tester);
  });

  testWidgets('mock tests show the chart, and All N tests opens History', (tester) async {
    await progressOf(tester, before: (h) async {
      await sitMock(h, right: true);
      await sitMock(h, right: false);
    });
    expect(find.text('Mock tests'), findsOneWidget);
    expect(find.byType(LineChart), findsOneWidget);
    await tapVisible(tester, find.text('All 2 tests ›'));
    await settle(tester);
    expect(find.text('Mock test history'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets("the tests link counts this bank's mock tests, and History shows only those", (tester) async {
    await progressOf(tester, wide: true, before: (h) async {
      h.banks = [...h.banks, syntheticBank()];
      await sitMock(h, right: true);
      await sitMock(h, right: false);
      await sitSyntheticMock(h);
    });
    await tapVisible(tester, find.text('All 2 tests ›'));
    await settle(tester);
    expect(find.text('Mock test history'), findsOneWidget);
    expect(find.text('Mock'), findsNWidgets(2));
    expect(find.text('Synthetic mock'), findsNothing);
    await unmount(tester);
  });

  testWidgets('a bank with no mock tests has no tests link, though another bank has some', (tester) async {
    await progressOf(tester, wide: true, before: (h) async {
      h.banks = [...h.banks, syntheticBank()];
      await sitMock(h, right: true);
    });
    await tapVisible(tester, find.text('Synthetic'));
    await settle(tester);
    expect(find.text('Sit a mock test to see your scores here.'), findsOneWidget);
    expect(find.textContaining('test ›'), findsNothing);
    await unmount(tester);
  });

  testWidgets('no mock tests says how to get a chart', (tester) async {
    await progressOf(tester, before: practiseOne);
    expect(find.text('Sit a mock test to see your scores here.'), findsOneWidget);
    expect(find.textContaining('tests ›'), findsNothing);
    await unmount(tester);
  });

  testWidgets('finding your way stays folded until tapped', (tester) async {
    await openProgress(tester);
    expect(find.text('Finding your way'), findsOneWidget);
    expect(find.text('Right place 1 of 2 times'), findsOneWidget);
    expect(find.text('Chapter 41 · right 1 of 1'), findsNothing);
    await tapVisible(tester, find.text('Finding your way'));
    await settle(tester);
    expect(find.text('Chapter 41 · right 1 of 1'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('there are no bars, By section or history list', (tester) async {
    await progressOf(tester, before: practiseOne);
    expect(find.text('By section'), findsNothing);
    expect(find.text('History'), findsNothing);
    expect(find.text('Practice run'), findsNothing);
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

  testWidgets('settings groups sit in shaded boxes, neighbours in different shades', (tester) async {
    tester.view.physicalSize = const Size(1080, 12000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final h = (await tester.runAsync(Harness.create))!;
    await tester.pumpWidget(h.app('/mcq/settings'));
    await settle(tester);
    final boxes = tester.widgetList<ShadeBox>(find.byType(ShadeBox)).toList();
    expect(boxes.map((b) => b.title), ['Look and feel', 'Banks shown', 'Progress backup', 'Problems']);
    for (var i = 1; i < boxes.length; i++) {
      expect(boxes[i].deep, isNot(boxes[i - 1].deep));
    }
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
