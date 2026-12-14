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

/// The placed bank with rules written out of book order.
Bank unorderedBank() {
  final b = guidedBank();
  GuideRule rule(String title, List<String> places) => GuideRule(title: title, text: title, places: places);
  return Bank(
    meta: b.meta,
    sections: b.sections,
    folder: b.folder,
    tests: const [],
    book: b.book,
    guide: [
      rule('About Part 7', ['7', '411']),
      rule('About Part 5', ['53']),
      rule('About Part 2', ['2']),
      rule('About Part 4', ['4', '5']),
    ],
    questionsBySection: b.questionsBySection,
  );
}

Future<Harness> openGuide(WidgetTester tester, {Bank? bank, String query = ''}) async {
  useTallPhone(tester);
  final h = (await tester.runAsync(() => Harness.create(banks: [bank ?? guidedBank()])))!;
  await tester.pumpWidget(h.app('/mcq/bank/placed/guide$query'));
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

  testWidgets('rules come in book order, by the first place each is about', (tester) async {
    await openGuide(tester, bank: unorderedBank());
    final titles = ['About Part 2', 'About Part 4', 'About Part 5', 'About Part 7'];
    final tops = [for (final t in titles) tester.getTopLeft(find.text(t).first).dy];
    expect([...tops]..sort(), tops);
    await unmount(tester);
  });

  testWidgets('with a Part chosen, only the rules about that Part show', (tester) async {
    await openGuide(tester, bank: unorderedBank(), query: '?part=4');
    expect(find.text('How Part 4 is laid out'), findsOneWidget);
    expect(find.text('About Part 4'), findsWidgets);
    expect(find.text('About Part 7'), findsWidgets);
    expect(find.text('About Part 2'), findsNothing);
    expect(find.text('About Part 5'), findsNothing);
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
