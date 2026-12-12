import 'package:bank_format/bank_format.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:lectrical_learn/modules/mcq/data/bank_store.dart';
import 'package:lectrical_learn/modules/mcq/data/session_repository.dart';
import 'package:lectrical_learn/modules/mcq/engine/selection.dart';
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

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await settle(tester, rounds: 5);
}

Future<void> tapLabel(WidgetTester tester, String label) async {
  await tester.tap(find.bySemanticsLabel(label));
  await settle(tester, rounds: 5);
}

Finder button(int n) => find.text(n == 1 ? 'Practise 1 question' : 'Practise $n questions');

FButton startButton(WidgetTester tester) => tester.widget<FButton>(find.byKey(const Key('start-practice')));

void main() {
  testWidgets('opens on Topics with three tabs', (tester) async {
    await open(tester);
    expect(find.text('Practise'), findsOneWidget);
    expect(find.text('B'), findsOneWidget); // the bank's title
    for (final t in ['Topics', 'Skills', 'Your stats', 'Earthing and bonding', 'All topics']) {
      expect(find.text(t), findsOneWidget);
    }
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

  testWidgets('ticking a smaller topic shows 1 of 3 chosen, and Topics (1)', (tester) async {
    await open(tester);
    await tapText(tester, 'Earthing and bonding');
    await tapText(tester, 'Bonding');
    expect(find.text('1 of 3 chosen'), findsOneWidget);
    expect(find.text('Topics (1)'), findsOneWidget);
    expect(find.byIcon(FLucideIcons.minus), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('the box chooses all of a topic without opening it', (tester) async {
    await open(tester);
    await tapLabel(tester, 'All of Earthing and bonding');
    expect(find.text('Bonding'), findsNothing);
    expect(find.text('All chosen'), findsOneWidget);
    expect(find.text('Topics (3)'), findsOneWidget);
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
    await tapText(tester, 'Skills');
    expect(find.text('Formulas'), findsNothing); // none in Bonding
    await tapText(tester, 'Tables');
    expect(button(1), findsOneWidget);
    expect(find.text('Skills (1)'), findsOneWidget);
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

  testWidgets('a section limit lists only the topics that have questions in it', (tester) async {
    await open(tester, query: '?sections=s2');
    expect(find.text('Heat and fire'), findsOneWidget);
    expect(find.text('Colours'), findsOneWidget);
    expect(find.text('Earthing and bonding'), findsNothing);
    await unmount(tester);
  });

  testWidgets('a big topic that a skill leaves with none is not listed', (tester) async {
    await open(tester);
    await tapText(tester, 'Skills');
    await tapText(tester, 'Formulas');
    await tapText(tester, 'Topics');
    expect(find.text('Earthing and bonding'), findsOneWidget);
    expect(find.text('Heat and fire'), findsNothing);
    expect(find.text('Colours'), findsNothing);
    await unmount(tester);
  });

  testWidgets('a topic you ticked stays listed so you can untick it', (tester) async {
    await open(tester);
    await tapText(tester, 'Colours');
    await tapText(tester, 'Earthing and bonding');
    await tapText(tester, 'Earthing');
    await tapText(tester, 'Skills');
    await tapText(tester, 'Tables'); // Earthing has none with Tables, but it is ticked
    await tapText(tester, 'Topics (2)');
    expect(find.text('Earthing'), findsOneWidget);
    expect(find.text('Bonding'), findsOneWidget);
    expect(find.text('PME supplies'), findsNothing);
    await unmount(tester);
  });

  testWidgets('skills and stats with none are hidden', (tester) async {
    await open(tester, seed: (h) => answered(h, {'e1': false}));
    await tapText(tester, 'Your stats');
    expect(find.text('Wrong last time'), findsOneWidget);
    expect(find.text('Not seen yet'), findsOneWidget);
    expect(find.text('Often wrong'), findsNothing);
    expect(find.text('Bookmarked'), findsNothing);
    await unmount(tester);
  });

  testWidgets('a tab with nothing to show says so', (tester) async {
    await open(tester);
    await tapText(tester, 'Earthing and bonding');
    await tapText(tester, 'Earthing');
    await tapText(tester, 'Skills');
    expect(find.text('Nothing here for these choices.'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('the bar lists choices, then +2', (tester) async {
    await open(tester);
    await tapText(tester, 'Colours');
    expect(find.text('Colours'), findsNWidgets(2));
    await tapText(tester, 'Earthing and bonding');
    for (final t in ['Earthing', 'Bonding']) {
      await tapText(tester, t);
    }
    expect(find.text('Earthing · Bonding · Colours'), findsOneWidget);
    await tapText(tester, 'Heat and fire');
    await tapText(tester, 'Fire');
    await tapText(tester, 'Skills');
    await tapText(tester, 'Tables');
    expect(find.text('Earthing · Bonding · Fire · +2'), findsOneWidget);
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

  testWidgets('the Skills tab is missing when there are no skills or difficulties', (tester) async {
    await open(tester, bank: practiceBank(skills: const []));
    expect(find.text('Skills'), findsNothing);
    expect(find.text('Your stats'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('How hard shows when difficulty is set', (tester) async {
    await open(tester, bank: practiceBank(skills: const [], difficulty: 1));
    await tapText(tester, 'Skills');
    expect(find.text('How hard'), findsOneWidget);
    expect(find.text('Hard'), findsNothing); // no hard questions
    await tapText(tester, 'Easy');
    expect(button(1), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('a section link limits everything and can be removed', (tester) async {
    await open(tester, query: '?sections=s2');
    expect(find.text('Section: Part 6'), findsOneWidget);
    expect(button(2), findsOneWidget);
    await tapText(tester, 'Colours');
    await tapLabel(tester, 'Remove section limit');
    expect(find.text('Section: Part 6'), findsNothing);
    expect(button(1), findsOneWidget); // Colours is still ticked
    await tapText(tester, 'Clear all');
    expect(button(6), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('a section with no questions says so', (tester) async {
    await open(tester, query: '?sections=none');
    expect(find.text('No questions in this section.'), findsOneWidget);
    expect(startButton(tester).onPress, isNull);
    await tapLabel(tester, 'Remove section limit');
    expect(find.text('No questions in this section.'), findsNothing);
    expect(button(6), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('a link to a section that has gone is ignored', (tester) async {
    await open(tester, query: '?sections=old');
    expect(find.textContaining('Section:'), findsNothing);
    expect(button(6), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('a bank with no questions says so', (tester) async {
    await open(tester, bank: tagBank([]));
    expect(find.text('No questions in this bank.'), findsOneWidget);
    expect(startButton(tester).onPress, isNull);
    await unmount(tester);
  });

  testWidgets('filter=wrong ticks Wrong last time', (tester) async {
    await open(tester, query: '?filter=wrong', seed: (h) => answered(h, {'e1': false, 'b1': true}));
    expect(find.text('Your stats (1)'), findsOneWidget);
    expect(find.text('Wrong last time'), findsNWidgets(2)); // the row and the bar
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
    expect(find.text('Your stats (1)'), findsOneWidget);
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
    await tapText(tester, 'Your stats');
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
    expect(find.text('All topics'), findsOneWidget);
    expect(button(6), findsOneWidget);
    expect(tester.takeException(), isNull);
    await unmount(tester);
  });

  testWidgets('starting uses the chosen questions', (tester) async {
    final h = await open(tester);
    await tapText(tester, 'Earthing and bonding');
    await tapText(tester, 'Bonding');
    await tester.tap(find.byKey(const Key('start-practice')));
    await settle(tester);
    final v = await tester.runAsync(() => h.sessions.findOpen(SessionMode.practice));
    expect(v!.items.map((i) => i.questionId).toSet(), {'b1', 'b2'});
    expect(v.session.title, 'Practice — B');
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

  testWidgets('the circle says how well the topic is going', (tester) async {
    await open(
      tester,
      seed: (h) async {
        for (var i = 0; i < 5; i++) {
          await answered(h, {'c1': false});
        }
      },
    );
    expect(find.bySemanticsLabel('Colours, Weak, 1 question'), findsOneWidget);
    expect(find.bySemanticsLabel('Heat and fire, Not enough answers yet, 1 question'), findsOneWidget);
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
    await open(tester, query: '?sections=s');
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const Key('practice-options')));
    await settle(tester);
    expect(tester.takeException(), isNull);
    await unmount(tester);
  });
}
