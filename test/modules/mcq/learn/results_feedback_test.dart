import 'package:bank_format/bank_format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:lectrical_learn/core/app_theme.dart';
import 'package:lectrical_learn/core/widgets/app_page.dart';
import 'package:lectrical_learn/modules/mcq/data/session_repository.dart';
import 'package:lectrical_learn/modules/mcq/engine/selection.dart';
import 'package:lectrical_learn/modules/mcq/learn/widgets/answer_ring.dart';
import 'package:lectrical_learn/modules/mcq/learn/widgets/place_box.dart';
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

/// A finished practice on [placedBank]: one question each in Chapters 41, 43,
/// 46 and 52, then two in 53. [marks] has r (right), w (wrong) or - (not
/// answered) for each, in that order.
Future<(Harness, String)> placedSession(WidgetTester tester, String marks) async {
  final bank = placedBank();
  final h = (await tester.runAsync(() => Harness.create(banks: [bank])))!;
  final id = (await tester.runAsync(() async {
    final qs = bank.questionsBySection['all']!;
    final id = await h.sessions.start(
      mode: SessionMode.practice,
      bankId: bank.meta.id,
      title: 'Practice',
      picked: [for (final q in qs) Picked(q, q.sectionId)],
    );
    final v = await h.sessions.load(id);
    for (var i = 0; i < marks.length; i++) {
      if (marks[i] == '-') continue;
      final s = v.snapshots[i];
      final chosen = marks[i] == 'r' ? s.correctIndex : (s.correctIndex + 1) % s.answers.length;
      await h.sessions.answer(v.items[i].id, chosen, timeMs: 1000);
    }
    await h.sessions.finish(id);
    return id;
  }))!;
  return (h, id);
}

Future<void> openResults(WidgetTester tester, Harness h, String id, {String query = ''}) async {
  await tester.pumpWidget(h.app('/mcq/session/$id/results$query'));
  await settle(tester);
}

/// Scrolls the page until [finder] has been built.
Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 8 && finder.evaluate().isEmpty; i++) {
    await tester.drag(find.byType(ListView).first, const Offset(0, -250));
    await tester.pump();
  }
}

const ch53 = 'Chapter 53 · Switchgear';
const ch41 = 'Chapter 41 · Protection against electric shock';
const ch43 = 'Chapter 43 · Protection against overcurrent';

void main() {
  testWidgets('results show one ring and right and wrong', (tester) async {
    usePhoneScreen(tester);
    final (h, id) = await finishedMock(tester);
    await openResults(tester, h, id);
    final ring = tester.widget<AnswerRing>(find.byType(AnswerRing).first);
    expect(ring.size, 96);
    expect(ring.tally.spoken, '60% right: 3 right, 1 wrong, 1 not tried');
    expect(find.text('3 right · 1 wrong · 1 not answered'), findsOneWidget);
    expect(find.text('✓ Pass · needed 60%'), findsOneWidget);
    expect(find.textContaining('Time taken'), findsNothing);
    expect(find.text('Question feedback'), findsNothing);
    await unmount(tester);
  });

  testWidgets('a practice has no pass or fail', (tester) async {
    usePhoneScreen(tester);
    final (h, id) = await placedSession(tester, 'rwrrrr');
    await openResults(tester, h, id);
    expect(find.text('5 right · 1 wrong'), findsOneWidget);
    expect(find.textContaining('needed'), findsNothing);
    await unmount(tester);
  });

  testWidgets('where you went wrong lists places worst first, three then more', (tester) async {
    usePhoneScreen(tester);
    final (h, id) = await placedSession(tester, 'wwwwww');
    await openResults(tester, h, id);
    expect(find.text('Where you went wrong'), findsOneWidget);
    final ys = [for (final row in [ch53, ch41, ch43]) tester.getTopLeft(find.text(row)).dy];
    expect(ys[0], lessThan(ys[1]));
    expect(ys[1], lessThan(ys[2]));
    expect(find.text('2 wrong'), findsOneWidget);
    expect(find.text('Chapter 46'), findsNothing);
    await tapVisible(tester, find.text('2 more places ›'));
    await settle(tester);
    expect(find.text('Chapter 46'), findsOneWidget);
    expect(find.text('Chapter 52'), findsOneWidget);
    expect(find.text('2 more places ›'), findsNothing);
    await unmount(tester);
  });

  testWidgets('a place row opens review at its first wrong question', (tester) async {
    usePhoneScreen(tester);
    final (h, id) = await placedSession(tester, 'rrrrrw');
    await openResults(tester, h, id);
    await tapVisible(tester, find.text(ch53));
    await settle(tester);
    expect(find.text('6 of 6'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('Practise the N starts practice on the wrong ones', (tester) async {
    usePhoneScreen(tester);
    final (h, id) = await finishedMock(tester);
    await openResults(tester, h, id);
    expect(find.text('Elsewhere'), findsOneWidget); // the synthetic bank has no places
    expect(find.text('Review wrong'), findsNothing);
    await tapVisible(tester, find.text('Practise the 2'));
    await settle(tester);
    expect(find.text('1 of 2'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('nothing wrong hides the box and the button', (tester) async {
    usePhoneScreen(tester);
    final (h, id) = await placedSession(tester, 'rrrrrr');
    await openResults(tester, h, id);
    expect(find.text('Where you went wrong'), findsNothing);
    expect(find.textContaining('Practise the'), findsNothing);
    expect(find.text('Review answers'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets("time's up is amber", (tester) async {
    usePhoneScreen(tester);
    final (h, id) = await finishedMock(tester);
    await openResults(tester, h, id, query: '?timeup=1');
    final box = tester.widget<StatusBox>(find.ancestor(of: find.text("Time's up"), matching: find.byType(StatusBox)));
    final c = tester.element(find.text("Time's up")).colours;
    expect(box.status, c.flag);
    await unmount(tester);
  });

  testWidgets('the more places row is as wide as its card', (tester) async {
    usePhoneScreen(tester);
    final (h, id) = await placedSession(tester, 'wwwwww');
    await openResults(tester, h, id);
    final more = find.text('2 more places ›');
    await scrollTo(tester, more);
    final row = tester.getSize(find.ancestor(of: more, matching: find.byWidgetPredicate((w) => w is FTappable)).first);
    final card = tester.getSize(find.ancestor(of: more, matching: find.byType(RowCard)));
    expect(row.width, closeTo(card.width, 1));
    await unmount(tester);
  });

  testWidgets('Practise the N counts only the wrong ones still in the bank', (tester) async {
    usePhoneScreen(tester);
    final (h, id) = await placedSession(tester, 'wwrrrr');
    final bank = placedBank();
    h.banks = [
      Bank(
        meta: bank.meta,
        sections: bank.sections,
        questionsBySection: {'all': bank.questionsBySection['all']!.skip(1).toList()},
        tests: bank.tests,
        folder: bank.folder,
        book: bank.book,
      ),
    ];
    await openResults(tester, h, id);
    await scrollTo(tester, find.textContaining('Practise the'));
    expect(find.text('Practise the 1'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('results still show when the bank has gone', (tester) async {
    usePhoneScreen(tester);
    final (h, id) = await placedSession(tester, 'wwrrrr');
    h.banks = [];
    await openResults(tester, h, id);
    expect(find.text('Chapter 41'), findsOneWidget);
    expect(find.text('Chapter 43'), findsOneWidget);
    expect(find.textContaining('Practise the'), findsNothing);
    expect(tester.takeException(), isNull);
    await unmount(tester);
  });

  testWidgets('review shows one question at a time', (tester) async {
    usePhoneScreen(tester);
    final (h, id) = await finishedMock(tester);
    await tester.pumpWidget(h.app('/mcq/session/$id/review'));
    await settle(tester);
    expect(find.text('1 of 5'), findsOneWidget);
    expect(find.text('Question 1'), findsOneWidget);
    expect(find.text('Question 2'), findsNothing);
    await tester.tap(find.text('Next'));
    await settle(tester);
    expect(find.text('2 of 5'), findsOneWidget);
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
    expect(find.text('Review answers'), findsOneWidget);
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
    expect(find.text('4 of 5'), findsOneWidget);
    expect(find.text('Question 4'), findsOneWidget);
    await unmount(tester);
  });
}
