import 'package:bank_format/bank_format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/data/session_repository.dart';

import '../../../helpers/app_harness.dart';
import '../../../helpers/fixture_bank.dart';
import 'place_steps_test.dart' show useTallPhone;

/// The placed bank with one more rule, about a chapter with no questions.
Bank guidedBank() {
  final b = placedBank();
  return Bank(
    meta: b.meta,
    sections: b.sections,
    folder: b.folder,
    tests: const [],
    book: b.book,
    guide: [...b.guide, const GuideRule(title: 'Inspection', text: 'Part 6 is about checking.', places: ['64'])],
    questionsBySection: b.questionsBySection,
  );
}

Future<Harness> openGuide(WidgetTester tester) async {
  useTallPhone(tester);
  final h = (await tester.runAsync(() => Harness.create(banks: [guidedBank()])))!;
  await tester.pumpWidget(h.app('/mcq/bank/placed/guide'));
  await settle(tester);
  return h;
}

void main() {
  testWidgets('lists each rule', (tester) async {
    await openGuide(tester);
    expect(find.text('How the book is laid out'), findsOneWidget);
    expect(find.text('Part 4 or Part 5?'), findsOneWidget);
    expect(find.text('Part 4 says what to achieve.'), findsOneWidget);
    expect(find.text('Chapter 43 · Protection against overcurrent'), findsOneWidget);
    expect(find.text('Chapter 53 · Switchgear'), findsOneWidget);
    expect(find.text('Inspection'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets("Practise these starts practice on that rule's places with the drill on", (tester) async {
    final h = await openGuide(tester);
    await tapVisible(tester, find.text('Practise these').first);
    await settle(tester);
    final v = (await tester.runAsync(() => h.sessions.findOpen(SessionMode.practice)))!;
    expect(v.snapshots.map((s) => s.questionId).toSet(), {'q-50000001', 'q-50000004', 'q-50000005'});
    expect(v.snapshots.every((s) => s.chapterStep != null), isTrue);
    expect(v.snapshots.every((s) => s.sectionStep == null), isTrue);
    await unmount(tester);
  });

  testWidgets('a rule with no questions cannot be started', (tester) async {
    final h = await openGuide(tester);
    expect(find.text('No questions here yet'), findsOneWidget);
    await tapVisible(tester, find.text('Practise these').last);
    await settle(tester);
    expect(await tester.runAsync(() => h.sessions.findOpen(SessionMode.practice)), isNull);
    expect(find.text('How the book is laid out'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('the bank screen shows the guide only when there is one', (tester) async {
    usePhoneScreen(tester);
    final h = (await tester.runAsync(() async => Harness.create(banks: [guidedBank(), await fixtureBank()])))!;
    await tester.pumpWidget(h.app('/mcq/bank/placed'));
    await settle(tester);
    expect(find.bySemanticsLabel('How the book is laid out'), findsOneWidget);
    await unmount(tester);
    await tester.pumpWidget(h.app('/mcq/bank/bs7671'));
    await settle(tester);
    expect(find.bySemanticsLabel('How the book is laid out'), findsNothing);
    await unmount(tester);
  });
}
