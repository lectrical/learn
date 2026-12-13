import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/data/session_repository.dart';
import 'package:lectrical_learn/modules/mcq/engine/place_choices.dart';

import '../../../helpers/app_harness.dart';
import '../../../helpers/fixture_bank.dart';
import 'place_steps_test.dart' show startDrill, useTallPhone;

/// A finished drill: Chapter 41 picked right, Chapter 53 picked for a Chapter 43 question.
Future<void> drilled(Harness h) async {
  final id = await startDrill(h, ['q-50000000', 'q-50000001'], drill: PlaceDrill.chapter);
  final v = await h.sessions.load(id);
  for (final (i, item) in v.items.indexed) {
    final s = v.snapshots[i];
    final pick = s.questionId == 'q-50000001' ? '53' : s.chapterStep!.correct;
    await h.sessions.pickChapter(item.id, pick);
    await h.sessions.answer(item.id, s.correctIndex, timeMs: 1000);
  }
  await h.sessions.finish(id);
}

Future<Harness> openProgress(WidgetTester tester, {bool picks = true}) async {
  useTallPhone(tester);
  final h = (await tester.runAsync(() => Harness.create(banks: [placedBank()])))!;
  if (picks) await tester.runAsync(() => drilled(h));
  await tester.pumpWidget(h.app('/mcq/progress'));
  await settle(tester);
  return h;
}

/// Finding your way is folded until tapped.
Future<void> openFindingYourWay(WidgetTester tester) async {
  await tapVisible(tester, find.text('Finding your way'));
  await settle(tester);
}

void main() {
  testWidgets('shows overlaps weakest first', (tester) async {
    await openProgress(tester);
    await openFindingYourWay(tester);
    const overlap = 'Section 433 or Section 533 · right 0 of 1';
    const weak = 'Chapter 43 · right 0 of 1';
    const strong = 'Chapter 41 · right 1 of 1';
    for (final t in [overlap, weak, strong]) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    double top(String t) => tester.getTopLeft(find.text(t)).dy;
    expect(top(overlap), lessThan(top(weak)));
    expect(top(weak), lessThan(top(strong)));
    await unmount(tester);
  });

  testWidgets('hidden until the learner has picked a place', (tester) async {
    await openProgress(tester, picks: false);
    expect(find.text('Finding your way'), findsNothing);
    await unmount(tester);
  });

  testWidgets('tapping an overlap starts practice on it', (tester) async {
    final h = await openProgress(tester);
    await openFindingYourWay(tester);
    await tapVisible(tester, find.text('Section 433 or Section 533 · right 0 of 1'));
    await settle(tester);
    final v = (await tester.runAsync(() => h.sessions.findOpen(SessionMode.practice)))!;
    expect(v.snapshots.map((s) => s.questionId).toSet(), {'q-50000001', 'q-50000004'});
    expect(v.snapshots.every((s) => s.chapterStep != null), isTrue);
    await unmount(tester);
  });
}
