import 'package:bank_format/bank_format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/engine/place_choices.dart';

import '../../../helpers/app_harness.dart';
import '../../../helpers/fixture_bank.dart';
import 'place_steps_test.dart' show startDrill, useTallPhone;

/// Opens a practice session (drill off) on [id] and picks its right answer.
Future<(Harness, String)> answer(WidgetTester tester, String id, {Bank? bank}) async {
  useTallPhone(tester);
  final h = (await tester.runAsync(() => Harness.create(banks: [bank ?? placedBank()])))!;
  final session = (await tester.runAsync(() => startDrill(h, [id], drill: PlaceDrill.off)))!;
  await tester.pumpWidget(h.app('/mcq/session/$session'));
  await settle(tester);
  await tapVisible(tester, find.text('right'));
  await settle(tester);
  return (h, session);
}

void main() {
  test('placePath gives the route through the book', () {
    expect(placePath('411'), 'Part 4 › Chapter 41 › Section 411');
    expect(placePath('46'), 'Part 4 › Chapter 46');
    expect(placePath('701'), 'Part 7 › Section 701');
  });

  testWidgets('shows the find note in order', (tester) async {
    await answer(tester, 'q-50000000');
    expect(find.text('How to find it'), findsOneWidget);
    final lines = [
      'Key words: mobile equipment, outdoors',
      'Why Section 411: Chapter 41 says when extra protection is needed.',
      'Not Section 531: Section 531 is about choosing the device.',
      'In the index: Socket-outlets',
    ];
    for (final l in lines) {
      expect(find.text(l), findsOneWidget, reason: l);
    }
    final tops = [for (final l in lines) tester.getTopLeft(find.text(l)).dy];
    expect(tops, [...tops]..sort());
    await unmount(tester);
  });

  testWidgets('without a note shows the place path', (tester) async {
    await answer(tester, 'q-50000001');
    expect(find.text('How to find it'), findsOneWidget);
    expect(find.text('Part 4 › Chapter 43 › Section 433'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('shows nothing for a question with no place', (tester) async {
    final b = placedBank();
    final unplaced = b.allQuestions.elementAt(1).copyWith(id: 'q-5000009f', reference: () => 'BS 7671 Appendix 4');
    final bank = Bank(
      meta: b.meta,
      sections: b.sections,
      folder: b.folder,
      tests: const [],
      questionsBySection: {'all': [...b.allQuestions, unplaced]},
    );
    await answer(tester, 'q-5000009f', bank: bank);
    expect(find.text('How to find it'), findsNothing);
    await unmount(tester);
  });

  testWidgets('review shows How to find it', (tester) async {
    final (h, id) = await answer(tester, 'q-50000000');
    await unmount(tester);
    await tester.runAsync(() => h.sessions.finish(id));
    await tester.pumpWidget(h.app('/mcq/session/$id/review'));
    await settle(tester);
    expect(find.text('How to find it'), findsOneWidget);
    expect(find.text('In the index: Socket-outlets'), findsOneWidget);
    await unmount(tester);
  });
}
