import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:lectrical_learn/core/app_theme.dart';
import 'package:lectrical_learn/modules/mcq/author/tick_box.dart';
import 'package:material_ui/material_ui.dart';

import 'author_tags_screen_test.dart' show authorTest, pump, tap, wait;
import 'bank_editor_test.dart' show folder;

const ads = 'Automatic disconnection';
const first = 'q-7f3a2c9e';
const second = 'q-1b2c3d4e';

/// true ticked, false empty, null partly ticked.
bool? ticked(WidgetTester tester, String key) => tester.widget<TickBox>(find.byKey(Key(key))).value;

BoxDecoration look(WidgetTester tester, String key) =>
    tester.widget<Container>(find.byKey(Key(key))).decoration! as BoxDecoration;

Future<void> openSection(WidgetTester tester) => tap(tester, find.text(ads).first);

void main() {
  authorTest('select all ticks every question shown, and is partly ticked when only some are', (tester) async {
    await pump(tester, '/mcq/author');
    await openSection(tester);
    expect(ticked(tester, 'select-all'), isFalse);
    expect(find.text('Select all'), findsOneWidget);

    await tap(tester, find.byKey(const Key('select-all')));
    expect(find.text('2 selected'), findsOneWidget);
    expect(ticked(tester, 'select-all'), isTrue);
    expect(ticked(tester, 'tick-$first'), isTrue);
    expect(ticked(tester, 'tick-$second'), isTrue);

    await tap(tester, find.byKey(const Key('tick-$first')));
    expect(find.text('1 selected'), findsOneWidget);
    expect(ticked(tester, 'select-all'), isNull, reason: 'partly ticked');
    expect(find.descendant(of: find.byKey(const Key('select-all')), matching: find.byIcon(FLucideIcons.minus)),
        findsOneWidget);
    expect(tester.getSemantics(find.byKey(const Key('select-all'))), isSemantics(isCheckStateMixed: true));

    await tap(tester, find.byKey(const Key('select-all')));
    expect(find.text('2 selected'), findsOneWidget, reason: 'from partly ticked, every question is ticked');

    await tap(tester, find.byKey(const Key('select-all')));
    expect(ticked(tester, 'select-all'), isFalse);
    expect(ticked(tester, 'tick-$first'), isFalse);
    expect(find.text('Select all'), findsOneWidget);
  });

  authorTest('select all takes only the questions the filters leave', (tester) async {
    await pump(
      tester,
      '/mcq/author',
      prepare: (e) async {
        final q = (await e.load(folder)).bank!.questionById(first)!;
        await e.saveQuestion(folder, q.copyWith(labels: ['claude-draft']));
      },
    );
    await openSection(tester);
    await tap(tester, find.text('Unchecked drafts'));
    await tap(tester, find.byKey(const Key('select-all')));
    expect(find.text('1 selected'), findsOneWidget);

    await tap(tester, find.text('Unchecked drafts'));
    expect(ticked(tester, 'tick-$first'), isTrue);
    expect(ticked(tester, 'tick-$second'), isFalse);
    expect(ticked(tester, 'select-all'), isNull);
  });

  authorTest('select all takes only the questions a search finds', (tester) async {
    await pump(tester, '/mcq/author');
    final search = find.descendant(of: find.byKey(const Key('pane-questions')), matching: find.byType(EditableText));
    await tester.enterText(search, 'NOT part of');
    await wait(tester);
    await tap(tester, find.byKey(const Key('select-all')));
    expect(find.text('1 selected'), findsOneWidget);
    expect(ticked(tester, 'tick-$second'), isTrue);
  });

  authorTest('a question can be ticked without holding Ctrl', (tester) async {
    await pump(tester, '/mcq/author');
    await openSection(tester);
    await tap(tester, find.byKey(const Key('tick-$second')));
    expect(find.text('1 selected'), findsOneWidget);
    expect(find.text('Choose a question, or press Ctrl+N for a new one'), findsOneWidget,
        reason: 'ticking does not open the question');
  });

  authorTest('a ticked card stands apart from the bar and from unticked cards by more than colour', (tester) async {
    await pump(tester, '/mcq/author');
    await openSection(tester);
    await tap(tester, find.byKey(const Key('tick-$first')));
    final colours = tester.element(find.text('New bank')).colours;
    final tickedCard = look(tester, 'question-card-$first');
    final plainCard = look(tester, 'question-card-$second');
    final bar = look(tester, 'selection-bar');

    expect(tickedCard.color, isNot(bar.color));
    expect(tickedCard.color, isNot(plainCard.color));

    // More than colour: a thicker edge in the chosen colour, and a tick.
    final tickedEdge = (tickedCard.border! as Border).top;
    final plainEdge = (plainCard.border! as Border).top;
    final barEdge = (bar.border! as Border).top;
    expect(tickedEdge.width, greaterThan(plainEdge.width));
    expect(tickedEdge.width, greaterThan(barEdge.width));
    expect(tickedEdge.color, colours.primary);
    expect(barEdge.color, isNot(colours.primary));
    Finder tick(String id) =>
        find.descendant(of: find.byKey(Key('question-card-$id')), matching: find.byIcon(FLucideIcons.check));
    expect(tick(first), findsOneWidget);
    expect(tick(second), findsNothing);
  });

  authorTest('the question open in the editor is marked apart from ticked ones', (tester) async {
    await pump(tester, '/mcq/author');
    await openSection(tester);
    await tap(tester, find.textContaining('Which of these is NOT part').first);
    Finder marker(String id) =>
        find.descendant(of: find.byKey(Key('question-card-$id')), matching: find.byKey(const Key('open-marker')));
    expect(marker(second), findsOneWidget);
    expect(marker(first), findsNothing);
    expect(ticked(tester, 'tick-$second'), isFalse, reason: 'opening a question does not tick it');
  });
}
