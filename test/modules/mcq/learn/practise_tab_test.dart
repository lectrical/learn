import 'package:bank_format/bank_format.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:lectrical_learn/modules/mcq/data/bank_store.dart';
import 'package:lectrical_learn/modules/mcq/data/session_repository.dart';
import 'package:lectrical_learn/modules/mcq/engine/selection.dart';
import 'package:lectrical_learn/modules/mcq/learn/practise_tab.dart';
import 'package:lectrical_learn/modules/mcq/learn/widgets/answer_ring.dart';
import 'package:lectrical_learn/modules/mcq/learn/widgets/tag_row.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/app_harness.dart';
import '../tags/tags_helpers.dart';

const topics = [
  TagDef(
    id: 'earthing-and-bonding',
    title: 'Earthing and bonding',
    children: [
      TagDef(id: 'earthing', title: 'Earthing'),
      TagDef(id: 'bonding', title: 'Bonding'),
      TagDef(id: 'pme', title: 'PME supplies'),
    ],
  ),
  TagDef(
    id: 'heat',
    title: 'Heat and fire',
    children: [
      TagDef(id: 'fire', title: 'Fire'),
      TagDef(id: 'hot', title: 'Hot surfaces'),
    ],
  ),
  TagDef(id: 'colours', title: 'Colours'),
  TagDef(id: 'volt-drop', title: 'Voltage drop'),
];
const skills = [TagDef(id: 'tables', title: 'Tables'), TagDef(id: 'formulas', title: 'Formulas')];
const sections = [
  SectionDef(id: 's', title: 'Part 4', file: 's.yaml'),
  SectionDef(id: 's2', title: 'Part 6', file: 's2.yaml'),
  SectionDef(id: 'none', title: 'Part 7', file: 'none.yaml'),
];

/// Six questions: earthing 1, bonding 2, PME 1, fire 1, colours 1.
Bank practiceBank({List<TagDef> topics = topics, List<TagDef> skills = skills, int? difficulty}) => tagBank(
  [
    tq('e1', tags: ['earthing'], difficulty: difficulty),
    tq('b1', tags: ['bonding', 'tables']),
    tq('b2', tags: ['bonding']),
    tq('p1', tags: ['pme', 'formulas']),
    tq('f1', tags: ['fire'], section: 's2'),
    tq('c1', tags: ['colours', 'tables'], section: 's2'),
  ].map((q) => q.copyWith(labels: ['paper-q16'])).toList(),
  topics: topics,
  skills: skills,
  sections: sections,
);

Future<Harness> open(WidgetTester tester, {Bank? bank, String query = '', Future<void> Function(Harness)? seed}) async {
  usePhoneScreen(tester);
  final h = (await tester.runAsync(() => Harness.create(banks: [bank ?? practiceBank()])))!;
  if (seed != null) await tester.runAsync(() => seed(h));
  await tester.pumpWidget(h.app('/mcq/bank/b/practice$query'));
  await settle(tester);
  return h;
}

/// Answers each question of a finished practice session, right or wrong.
Future<void> answered(Harness h, Map<String, bool> right) async {
  final bank = h.banks.first;
  final id = await h.sessions.start(
    mode: SessionMode.practice,
    bankId: 'b',
    title: 'Practice',
    picked: [for (final q in right.keys) Picked(bank.questionById(q)!, bank.questionById(q)!.sectionId)],
  );
  final v = await h.sessions.load(id);
  for (final (i, ok) in right.values.indexed) {
    final correct = v.snapshots[i].correctIndex;
    await h.sessions.answer(v.items[i].id, ok ? correct : (correct + 1) % 3, timeMs: 1000);
  }
  await h.sessions.finish(id);
}

Future<void> tapText(WidgetTester tester, String text) => tapShown(tester, find.text(text));

Future<void> tapLabel(WidgetTester tester, String label) => tapShown(tester, find.bySemanticsLabel(label));

/// Taps [finder], first scrolling the list just far enough to show it, and
/// lets the screen settle.
Future<void> tapShown(WidgetTester tester, Finder finder) async {
  final list = find.descendant(of: find.byType(PractiseTab), matching: find.byType(Scrollable)).first;
  for (final step in [-150.0, 150.0]) {
    for (var i = 0; i < 10 && finder.hitTestable().evaluate().isEmpty; i++) {
      await tester.drag(list, Offset(0, step));
      await tester.pump();
    }
  }
  await tester.tap(finder);
  await settle(tester, rounds: 5);
}

Finder button(int n) => find.text(n == 1 ? 'Practise 1 question' : 'Practise $n questions');

/// A row titled [title] in one of the boxes, leaving out the footer's chips.
Finder listed(String title) => find.descendant(of: find.byType(TagRow), matching: find.text(title));

FButton startButton(WidgetTester tester) => tester.widget<FButton>(find.byKey(const Key('start-practice')));

void main() {
  testWidgets('a bank with no places opens on Topic, with Your stats folded', (tester) async {
    await open(tester);
    expect(find.text('Parts'), findsNothing);
    expect(find.text('Topic'), findsOneWidget);
    expect(find.text('Earthing and bonding'), findsOneWidget);
    expect(find.bySemanticsLabel('Your stats: any'), findsOneWidget);
    expect(find.text('Bonding'), findsNothing);
    expect(button(6), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('tapping a topic opens it; opening another closes it', (tester) async {
    await open(tester);
    await tapText(tester, 'Earthing and bonding');
    expect(find.text('Bonding'), findsOneWidget);
    await tapText(tester, 'Heat and fire');
    expect(find.text('Bonding'), findsNothing);
    expect(find.text('Fire'), findsOneWidget);
    await tapText(tester, 'Heat and fire');
    expect(find.text('Fire'), findsNothing);
    await unmount(tester);
  });

  testWidgets('a topic with nothing inside it is ticked by tapping the row', (tester) async {
    await open(tester);
    await tapText(tester, 'Colours');
    expect(button(1), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('ticking a smaller topic shows 1 of 3 chosen, and a chip', (tester) async {
    await open(tester);
    await tapText(tester, 'Earthing and bonding');
    await tapText(tester, 'Bonding');
    expect(find.text('1 of 3 chosen'), findsOneWidget);
    expect(find.bySemanticsLabel('Remove Bonding'), findsOneWidget);
    expect(find.byIcon(FLucideIcons.minus), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('the box chooses all of a topic without opening it', (tester) async {
    await open(tester);
    await tapLabel(tester, 'All of Earthing and bonding');
    expect(find.text('Bonding'), findsNothing);
    expect(find.text('All chosen'), findsOneWidget);
    expect(find.bySemanticsLabel('Remove Earthing and bonding'), findsOneWidget);
    expect(button(4), findsOneWidget);
    await tapLabel(tester, 'All of Earthing and bonding');
    expect(button(6), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('counts and the button follow the choices', (tester) async {
    await open(tester);
    await tapText(tester, 'Earthing and bonding');
    await tapText(tester, 'Bonding');
    expect(button(2), findsOneWidget);
    expect(find.text('Skill'), findsOneWidget);
    expect(find.text('Formulas'), findsNothing); // none in Bonding
    await tapText(tester, 'Tables');
    expect(button(1), findsOneWidget);
    expect(find.bySemanticsLabel('Remove Tables'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('a topic with no questions is not listed', (tester) async {
    await open(tester);
    expect(find.text('Colours'), findsOneWidget);
    expect(find.text('Voltage drop'), findsNothing);
    await tapText(tester, 'Heat and fire');
    expect(find.text('Fire'), findsOneWidget);
    expect(find.text('Hot surfaces'), findsNothing);
    await unmount(tester);
  });

  testWidgets('a big topic that a skill leaves with none is not listed', (tester) async {
    await open(tester);
    await tapText(tester, 'Tables');
    expect(find.text('Earthing and bonding'), findsOneWidget);
    expect(find.text('Colours'), findsOneWidget);
    expect(find.text('Heat and fire'), findsNothing);
    await unmount(tester);
  });

  testWidgets('topics that would narrow nothing are hidden, and the box is named by what it shows', (tester) async {
    await open(tester);
    await tapText(tester, 'Formulas'); // leaves p1 alone, in PME supplies
    expect(find.text('Earthing and bonding'), findsNothing);
    expect(listed('Formulas'), findsOneWidget);
    expect(find.text('Skill'), findsOneWidget);
    expect(find.text('Topic'), findsNothing);
    await unmount(tester);
  });

  testWidgets('a topic you ticked stays listed so you can untick it', (tester) async {
    await open(tester);
    await tapText(tester, 'Colours');
    await tapText(tester, 'Earthing and bonding');
    await tapText(tester, 'Earthing');
    await tapText(tester, 'Tables'); // Earthing has none with Tables, but it is ticked
    expect(listed('Earthing'), findsOneWidget);
    expect(listed('Bonding'), findsOneWidget);
    expect(listed('PME supplies'), findsNothing);
    await unmount(tester);
  });

  testWidgets('skills that would find nothing are hidden', (tester) async {
    await open(tester);
    await tapText(tester, 'Earthing and bonding');
    await tapText(tester, 'Earthing');
    expect(find.text('Tables'), findsNothing);
    expect(find.text('Formulas'), findsNothing);
    expect(find.text('Skill'), findsNothing);
    await unmount(tester);
  });

  testWidgets('stats with none are hidden', (tester) async {
    await open(tester, seed: (h) => answered(h, {'e1': false}));
    await tapLabel(tester, 'Your stats: any');
    expect(find.text('Wrong last time'), findsOneWidget);
    expect(find.text('Not seen yet'), findsOneWidget);
    expect(find.text('Often wrong'), findsNothing);
    expect(find.text('Bookmarked'), findsNothing);
    await unmount(tester);
  });

  testWidgets('the footer shows each choice as a chip', (tester) async {
    await open(tester);
    await tapText(tester, 'Colours');
    await tapText(tester, 'Earthing and bonding');
    for (final t in ['Earthing', 'Bonding']) {
      await tapText(tester, t);
    }
    for (final t in ['Earthing', 'Bonding', 'Colours']) {
      expect(find.bySemanticsLabel('Remove $t'), findsOneWidget);
    }
    await unmount(tester);
  });

  testWidgets('Clear all shows only when something is chosen', (tester) async {
    await open(tester);
    expect(find.text('Clear all'), findsNothing);
    await tapText(tester, 'Colours');
    await tapText(tester, 'Clear all');
    expect(find.text('Clear all'), findsNothing);
    expect(button(6), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('more than the limit says of 43 above the button', (tester) async {
    await open(
      tester,
      bank: tagBank([
        for (var i = 0; i < 43; i++) tq('q$i', tags: ['colours']),
      ], topics: topics),
    );
    expect(button(20), findsOneWidget);
    expect(find.text('20 of 43 questions'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('options popup changes count, order and timer, and is remembered', (tester) async {
    final h = await open(tester);
    await tapText(tester, 'Up to 20 · Random · Answers fixed · No timer');
    for (final t in ['10', 'In order', '30 min']) {
      await tapText(tester, t);
    }
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('Up to 10 · In order · Answers fixed · 30 min'), findsOneWidget);
    expect((h.settings.practiceCount, h.settings.practiceRandom, h.settings.practiceTimer), (10, false, 30));
    await tapText(tester, 'Up to 10 · In order · Answers fixed · 30 min');
    await tapText(tester, 'All');
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('All questions · In order · Answers fixed · 30 min'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('options popup chooses the answer order, and it is remembered', (tester) async {
    final h = await open(tester);
    await tapText(tester, 'Up to 20 · Random · Answers fixed · No timer');
    expect(find.text('Question order'), findsOneWidget);
    expect(find.text('Answer order'), findsOneWidget);
    await tapText(tester, 'Shuffled');
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(h.settings.shuffleAnswers, isTrue);
    expect(find.text('Up to 20 · Random · Answers shuffled · No timer'), findsOneWidget);
    await tapText(tester, 'Up to 20 · Random · Answers shuffled · No timer');
    await tapText(tester, 'Fixed');
    expect(h.settings.shuffleAnswers, isFalse);
    await unmount(tester);
  });

  testWidgets('there is no Skill heading when there are no skills or difficulties', (tester) async {
    await open(tester, bank: practiceBank(skills: const []));
    expect(find.text('Skill'), findsNothing);
    expect(find.bySemanticsLabel('Your stats: any'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('How hard shows when difficulty is set', (tester) async {
    await open(tester, bank: practiceBank(skills: const [], difficulty: 1));
    expect(find.text('How hard'), findsOneWidget);
    expect(find.text('Hard'), findsNothing); // no hard questions
    await tapText(tester, 'Easy');
    expect(button(1), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('a bank with no questions says so', (tester) async {
    await open(tester, bank: tagBank([]));
    expect(find.text('No questions in this bank.'), findsOneWidget);
    expect(startButton(tester).onPress, isNull);
    await unmount(tester);
  });

  testWidgets('filter=wrong opens Your stats with Wrong last time ticked', (tester) async {
    await open(tester, query: '?filter=wrong', seed: (h) => answered(h, {'e1': false, 'b1': true}));
    expect(listed('Wrong last time'), findsOneWidget);
    expect(find.bySemanticsLabel('Remove Wrong last time'), findsOneWidget);
    expect(find.text('Earthing and bonding'), findsNothing);
    expect(button(1), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('filter=wrong with none says so', (tester) async {
    await open(tester, query: '?filter=wrong', seed: (h) => answered(h, {'e1': true}));
    expect(find.text('Nothing wrong last time.'), findsOneWidget);
    expect(button(6), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('filter=bookmarked ticks Bookmarked', (tester) async {
    await open(tester, query: '?filter=bookmarked', seed: (h) => h.sessions.toggleBookmark('b', 'b1'));
    expect(find.bySemanticsLabel('Remove Bookmarked'), findsOneWidget);
    expect(button(1), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('filter=bookmarked with none says so', (tester) async {
    await open(tester, query: '?filter=bookmarked');
    expect(find.text('No bookmarks yet.'), findsOneWidget);
    expect(button(6), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('a bank with no topics lists its sections', (tester) async {
    await open(
      tester,
      bank: practiceBank(topics: const [], skills: const []),
    );
    expect(find.text('Part 4'), findsOneWidget);
    await tapText(tester, 'Part 6');
    expect(button(2), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('no answers yet shows the stats message', (tester) async {
    await open(tester);
    await tapLabel(tester, 'Your stats: any');
    expect(find.text('Answer some questions and the app will start to spot patterns here.'), findsOneWidget);
    expect(find.text('Not seen yet'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('a bank update that removes a ticked topic drops it', (tester) async {
    final h = await open(tester);
    await tapText(tester, 'Colours');
    expect(button(1), findsOneWidget);
    h.banks = [practiceBank(topics: topics.sublist(0, 2))];
    ProviderScope.containerOf(tester.element(find.byType(FScaffold).first)).invalidate(banksProvider);
    await settle(tester);
    expect(find.text('Colours'), findsNothing);
    expect(find.bySemanticsLabel('Remove Colours'), findsNothing);
    expect(button(6), findsOneWidget);
    expect(tester.takeException(), isNull);
    await unmount(tester);
  });

  testWidgets('starting uses the chosen questions, titled by them', (tester) async {
    final h = await open(tester);
    await tapText(tester, 'Earthing and bonding');
    await tapText(tester, 'Bonding');
    await tester.tap(find.byKey(const Key('start-practice')));
    await settle(tester);
    final v = await tester.runAsync(() => h.sessions.findOpen(SessionMode.practice));
    expect(v!.items.map((i) => i.questionId).toSet(), {'b1', 'b2'});
    expect(v.session.title, 'Bonding');
    await unmount(tester);
  });

  testWidgets('starting with nothing chosen is titled with the bank', (tester) async {
    final h = await open(tester);
    await tester.tap(find.byKey(const Key('start-practice')));
    await settle(tester);
    final v = await tester.runAsync(() => h.sessions.findOpen(SessionMode.practice));
    expect(v!.session.title, 'B');
    await unmount(tester);
  });

  testWidgets('starting uses the options', (tester) async {
    final h = await open(
      tester,
      seed: (h) async {
        await h.settings.setPracticeCount(3);
        await h.settings.setPracticeRandom(false);
        await h.settings.setPracticeTimer(10);
      },
    );
    await tester.tap(find.byKey(const Key('start-practice')));
    await settle(tester);
    final v = await tester.runAsync(() => h.sessions.findOpen(SessionMode.practice));
    expect(v!.items.map((i) => i.questionId), ['e1', 'b1', 'b2']);
    expect(v.session.limitSeconds, 600);
    // Answers fixed, the first time: as written in the bank.
    final bank = h.banks.first;
    for (final (i, item) in v.items.indexed) {
      expect(v.snapshots[i].answers, bank.questionById(item.questionId)!.answers.map((a) => a.text).toList());
    }
    await unmount(tester);
  });

  testWidgets('labels are never shown', (tester) async {
    await open(tester);
    await tapText(tester, 'Earthing and bonding');
    expect(find.textContaining('paper-q'), findsNothing);
    await unmount(tester);
  });

  testWidgets('fits with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await open(tester, bank: whereBank(), query: '?place=41');
    expect(tester.takeException(), isNull);
    await tapText(tester, 'Parts');
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const Key('practice-options')));
    await settle(tester);
    expect(tester.takeException(), isNull);
    await unmount(tester);
  });

  whereTests();
}

const whereTopics = [
  TagDef(id: 'rcd', title: 'RCD protection'),
  TagDef(id: 'adis', title: 'Automatic disconnection'),
  TagDef(id: 'oc', title: 'Overcurrent protection'),
  TagDef(id: 'fire', title: 'Fire'),
  TagDef(id: 'bath', title: 'Bathrooms'),
  TagDef(id: 'defs', title: 'Definitions'),
];

/// Eight questions across Parts 4, 5 and 7, and one with no place.
Bank whereBank({bool withA7 = true, bool guide = false}) {
  Question q(String id, String? ref, String topic) => tq(id, tags: [topic]).copyWith(reference: () => ref);
  final b = tagBank([
    q('a1', 'BS 7671 Reg 411.3.3', 'rcd'),
    q('a2', 'BS 7671 Reg 415.1.1', 'rcd'),
    q('a3', 'BS 7671 Reg 411.4.5', 'adis'),
    q('a4', 'BS 7671 Reg 433.1.1', 'oc'),
    q('a5', 'BS 7671 Reg 531.3.3', 'rcd'),
    q('a6', 'BS 7671 Chapter 42', 'fire'),
    if (withA7) q('a7', 'BS 7671 Reg 701.411.3.3', 'bath'),
    q('a8', null, 'defs'),
  ], topics: whereTopics);
  return Bank(
    meta: b.meta,
    sections: b.sections,
    questionsBySection: b.questionsBySection,
    tests: const [],
    folder: b.folder,
    topics: b.topics,
    book: const [
      BookEntry(
        id: '4',
        title: 'Protection for safety',
        children: [BookEntry(id: '41', title: 'Protection against electric shock')],
      ),
      BookEntry(id: '5', title: 'Selection and erection'),
      BookEntry(id: '7', title: 'Special locations'),
    ],
    guide: guide
        ? const [
            GuideRule(title: 'Part 4 or Part 5?', text: 'Part 4 says what to achieve.', places: ['4', '5']),
            GuideRule(title: 'Try Part 7 first', text: 'Part 7 changes the general rules.', places: ['7']),
          ]
        : const [],
  );
}

AnswerRing? ringOf(WidgetTester tester, String spoken) {
  final f = find.byWidgetPredicate((w) => w is AnswerRing && w.tally.spoken == spoken);
  return f.evaluate().isEmpty ? null : tester.widget<AnswerRing>(f.first);
}

void whereTests() {
  group('where in the book', () {
    testWidgets('opens on the Parts box, listing them', (tester) async {
      await open(tester, bank: whereBank());
      expect(find.text('Parts'), findsOneWidget);
      for (final p in ['Part 4', 'Part 5', 'Part 7']) {
        expect(find.text(p), findsOneWidget);
      }
      expect(find.text('Protection for safety'), findsOneWidget);
      expect(find.bySemanticsLabel('Topic: any'), findsOneWidget);
      expect(find.bySemanticsLabel('Your stats: any'), findsOneWidget);
      expect(button(8), findsOneWidget);
      await unmount(tester);
    });

    testWidgets("choosing Part 4 folds Where and opens Topic with only Part 4's topics", (tester) async {
      await open(tester, bank: whereBank());
      await tapText(tester, 'Part 4');
      for (final t in ['RCD protection', 'Automatic disconnection', 'Overcurrent protection', 'Fire']) {
        expect(find.text(t), findsOneWidget);
      }
      expect(find.text('Bathrooms'), findsNothing);
      expect(find.text('Definitions'), findsNothing);
      expect(find.text('Part 5'), findsNothing);
      expect(button(5), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('Part 4 then RCD protection gives 2 questions', (tester) async {
      await open(tester, bank: whereBank());
      await tapText(tester, 'Part 4');
      await tapText(tester, 'RCD protection');
      expect(button(2), findsOneWidget);
      await unmount(tester);
    });

    testWidgets("Narrow to a chapter lists only that Part's chapters", (tester) async {
      await open(tester, bank: whereBank());
      await tapText(tester, 'Part 4');
      await tapLabel(tester, 'Narrow to a chapter');
      for (final ch in ['Chapter 41', 'Chapter 42', 'Chapter 43']) {
        expect(find.text(ch), findsOneWidget);
      }
      expect(find.text('Part 5'), findsNothing);
      await tapText(tester, 'Chapter 41');
      expect(find.bySemanticsLabel('Back to all of Part 4'), findsOneWidget);
      expect(find.bySemanticsLabel('Remove Chapter 41'), findsOneWidget);
      expect(find.text('Protection against electric shock'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'^RCD protection, 2 questions')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'^Automatic disconnection, 1 question')), findsOneWidget);
      expect(find.text('Overcurrent protection'), findsNothing);
      await unmount(tester);
    });

    testWidgets('narrowing says which place it narrows, with a way back to all of it', (tester) async {
      await open(tester, bank: whereBank());
      await tapText(tester, 'Part 4');
      await tapLabel(tester, 'Narrow to a chapter');
      expect(find.text('‹ All of Part 4'), findsOneWidget);
      await tapText(tester, '‹ All of Part 4');
      expect(find.text('Chapter 41'), findsNothing);
      expect(find.bySemanticsLabel('Remove Part 4'), findsOneWidget);
      expect(button(5), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('tapping Part 4 in the path goes back to all of Part 4', (tester) async {
      await open(tester, bank: whereBank());
      await tapText(tester, 'Part 4');
      await tapLabel(tester, 'Narrow to a chapter');
      await tapText(tester, 'Chapter 41');
      expect(button(3), findsOneWidget);
      await tapLabel(tester, 'Back to all of Part 4');
      expect(button(5), findsOneWidget);
      expect(find.text('Chapter 41'), findsNothing);
      await unmount(tester);
    });

    testWidgets('a chapter keeps its questions with no section', (tester) async {
      await open(tester, bank: whereBank());
      await tapText(tester, 'Part 4');
      await tapLabel(tester, 'Narrow to a chapter');
      await tapText(tester, 'Chapter 42');
      expect(button(1), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('✕ clears the place', (tester) async {
      await open(tester, bank: whereBank());
      await tapText(tester, 'Part 4');
      await tapLabel(tester, 'Clear place');
      expect(button(8), findsOneWidget);
      expect(find.text('Part 7'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets("Topic is hidden when it can't narrow", (tester) async {
      await open(tester, bank: whereBank());
      await tapText(tester, 'Part 7');
      expect(find.text('Topic'), findsNothing);
      expect(find.bySemanticsLabel('Topic: any'), findsNothing);
      expect(button(1), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('ticking a topic first shrinks the Parts', (tester) async {
      await open(tester, bank: whereBank());
      await tapLabel(tester, 'Topic: any');
      await tapText(tester, 'RCD protection');
      await tapText(tester, 'Parts');
      expect(find.bySemanticsLabel(RegExp(r'^Part 4, Protection for safety, 2 questions')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'^Part 5, Selection and erection, 1 question')), findsOneWidget);
      expect(find.text('Part 7'), findsNothing);
      await unmount(tester);
    });

    testWidgets('ticking keeps the Topic box open', (tester) async {
      await open(tester, bank: whereBank());
      await tapText(tester, 'Part 4');
      await tapText(tester, 'RCD protection');
      await tapText(tester, 'Fire');
      expect(find.text('Automatic disconnection'), findsOneWidget);
      expect(button(3), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('a folded Topic box names what is ticked', (tester) async {
      await open(tester, bank: whereBank());
      await tapText(tester, 'Part 4');
      await tapText(tester, 'RCD protection');
      await tapText(tester, 'Fire');
      await tapLabel(tester, 'Your stats: any');
      expect(find.text('RCD protection, Fire'), findsOneWidget);
      expect(find.text('Automatic disconnection'), findsNothing);
      await tapLabel(tester, 'Clear RCD protection, Fire');
      expect(button(5), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('Your stats is folded until tapped, and its rows have no ring', (tester) async {
      await open(tester, bank: whereBank(), seed: (h) => answered(h, {'a1': false}));
      expect(find.text('Wrong last time'), findsNothing);
      await tapLabel(tester, 'Your stats: any');
      expect(find.text('Wrong last time'), findsOneWidget);
      final row = find.ancestor(of: find.text('Wrong last time'), matching: find.byType(TagRow));
      expect(find.descendant(of: row, matching: find.byType(AnswerRing)), findsNothing);
      await unmount(tester);
    });

    testWidgets('a chip removes its choice', (tester) async {
      await open(tester, bank: whereBank());
      await tapText(tester, 'Part 4');
      await tapText(tester, 'RCD protection');
      expect(find.bySemanticsLabel('Remove Part 4'), findsOneWidget);
      await tapLabel(tester, 'Remove RCD protection');
      expect(button(5), findsOneWidget);
      await tapLabel(tester, 'Remove Part 4');
      expect(button(8), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('starting titles the session by what was chosen', (tester) async {
      final h = await open(tester, bank: whereBank());
      await tapText(tester, 'Part 4');
      await tapText(tester, 'RCD protection');
      await tester.tap(find.byKey(const Key('start-practice')));
      await settle(tester);
      final v = await tester.runAsync(() => h.sessions.findOpen(SessionMode.practice));
      expect(v!.items.map((i) => i.questionId).toSet(), {'a1', 'a2'});
      expect(v.session.title, 'Part 4 › RCD protection');
      await unmount(tester);
    });

    testWidgets('a row\'s ring is for the questions it would give', (tester) async {
      await open(tester, bank: whereBank(), seed: (h) => answered(h, {'a1': true, 'a2': false}));
      await tapText(tester, 'Part 4');
      expect(ringOf(tester, '50% right: 1 right, 1 wrong'), isNotNull); // RCD protection in Part 4
      expect(find.bySemanticsLabel(RegExp(r'^RCD protection, 2 questions, 50% right')), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('place=41 opens with Chapter 41 chosen and Topic open', (tester) async {
      await open(tester, bank: whereBank(), query: '?place=41');
      expect(find.bySemanticsLabel('Back to all of Part 4'), findsOneWidget);
      expect(find.text('RCD protection'), findsOneWidget);
      expect(button(3), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('a step back in the path is at least 48 wide, however short its words', (tester) async {
      // The test font draws every letter 1 em wide; small text stands in for a phone's narrower font.
      tester.platformDispatcher.textScaleFactorTestValue = 0.4;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await open(tester, bank: whereBank(), query: '?place=41');
      final step = tester.getSize(find.bySemanticsLabel('Back to all of Part 4'));
      expect(step.width, greaterThanOrEqualTo(48));
      expect(step.height, greaterThanOrEqualTo(48));
      await unmount(tester);
    });

    testWidgets('a place link that finds nothing is ignored', (tester) async {
      await open(tester, bank: whereBank(), query: '?place=99');
      expect(find.text('Part 7'), findsOneWidget);
      expect(find.bySemanticsLabel('Clear place'), findsNothing);
      expect(button(8), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('a bank update that removes the chosen place clears it', (tester) async {
      final h = await open(tester, bank: whereBank());
      await tapText(tester, 'Part 7');
      expect(button(1), findsOneWidget);
      h.banks = [whereBank(withA7: false)];
      ProviderScope.containerOf(tester.element(find.byType(FScaffold).first)).invalidate(banksProvider);
      await settle(tester);
      expect(tester.takeException(), isNull);
      expect(find.bySemanticsLabel('Clear place'), findsNothing);
      expect(find.text('Part 4'), findsOneWidget);
      expect(button(7), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('a visit to the Mock test tab keeps what was chosen', (tester) async {
      await open(tester, bank: whereBank());
      await tapText(tester, 'Part 4');
      await tapText(tester, 'RCD protection');
      expect(button(2), findsOneWidget);
      await tester.tap(find.text('Mock test'));
      await settle(tester);
      await tester.tap(find.text('Practise'));
      await settle(tester);
      expect(find.bySemanticsLabel('Remove RCD protection'), findsOneWidget);
      expect(button(2), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('a bank update that removes every place opens Topic', (tester) async {
      final h = await open(tester, bank: whereBank());
      expect(find.text('Part 4'), findsOneWidget);
      h.banks = [practiceBank()];
      ProviderScope.containerOf(tester.element(find.byType(FScaffold).first)).invalidate(banksProvider);
      await settle(tester);
      expect(find.text('Parts'), findsNothing);
      expect(find.text('Earthing and bonding'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('a bank first loaded empty opens Where once it has questions', (tester) async {
      final h = await open(tester, bank: tagBank(const []));
      expect(find.text('No questions in this bank.'), findsOneWidget);
      h.banks = [whereBank()];
      ProviderScope.containerOf(tester.element(find.byType(FScaffold).first)).invalidate(banksProvider);
      await settle(tester);
      expect(find.text('Part 4'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('a bank with no places starts on Topic', (tester) async {
      await open(tester);
      expect(find.text('Parts'), findsNothing);
      expect(find.text('Earthing and bonding'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('the guide button shows when the bank has a guide, and opens it', (tester) async {
      await open(tester, bank: whereBank());
      expect(find.bySemanticsLabel('How the book is laid out'), findsNothing);
      await unmount(tester);
      await open(tester, bank: whereBank(guide: true));
      await tapLabel(tester, 'How the book is laid out');
      expect(find.text('Part 4 or Part 5?'), findsOneWidget);
      expect(find.text('Try Part 7 first'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('the guide button is a help icon by the Parts heading', (tester) async {
      await open(tester, bank: whereBank(guide: true));
      final button = find.ancestor(of: find.byIcon(FLucideIcons.circleQuestionMark), matching: find.byType(FButton));
      expect(button, findsOneWidget);
      await unmount(tester);
    });

    testWidgets('with a Part chosen, the guide shows only that Part', (tester) async {
      await open(tester, bank: whereBank(guide: true));
      await tapText(tester, 'Part 7');
      await tapLabel(tester, 'How Part 7 is laid out');
      expect(find.text('Try Part 7 first'), findsOneWidget);
      expect(find.text('Part 4 or Part 5?'), findsNothing);
      await unmount(tester);
    });
  });
}
