import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/core/app_theme.dart';
import 'package:lectrical_learn/core/aura.dart';
import 'package:lectrical_learn/modules/mcq/data/answer_log.dart';
import 'package:lectrical_learn/modules/mcq/learn/widgets/answer_ring.dart';
import 'package:material_ui/material_ui.dart';

Future<void> show(WidgetTester tester, AnswerRing ring) => tester.pumpWidget(
  MaterialApp(
    theme: materialTheme(auraDark, desktop: false),
    home: AppTheme(
      desktop: false,
      child: Material(child: Center(child: ring)),
    ),
  ),
);

void main() {
  testWidgets('shows % right in the middle, and says it in words', (tester) async {
    await show(tester, const AnswerRing(tally: AnswerTally(right: 130, wrong: 50, notTried: 525)));
    expect(find.text('18'), findsOneWidget);
    expect(find.bySemanticsLabel('18% right: 130 right, 50 wrong, 525 not tried'), findsOneWidget);
    expect(tester.getSize(find.byType(AnswerRing)), const Size(34, 34));
  });

  testWidgets('an unmarked ring never shows % right, even when asked for a number', (tester) async {
    await show(tester, const AnswerRing(tally: AnswerTally(right: 1, wrong: 1, notTried: 2), marked: false));
    expect(find.text('50'), findsNothing);
    expect(find.byType(Text), findsNothing);
    expect(find.bySemanticsLabel('2 of 4 answered'), findsOneWidget);
  });

  testWidgets('shows – before anything is tried', (tester) async {
    await show(tester, const AnswerRing(tally: AnswerTally(right: 0, wrong: 0, notTried: 40)));
    expect(find.text('–'), findsOneWidget);
    expect(find.bySemanticsLabel('Not tried yet: 40 questions'), findsOneWidget);
  });

  testWidgets('a big ring adds %', (tester) async {
    await show(tester, const AnswerRing(tally: AnswerTally(right: 43, wrong: 17, notTried: 0), size: 96));
    expect(find.text('71%'), findsOneWidget);
  });

  testWidgets('a header ring has no number', (tester) async {
    await show(
      tester,
      const AnswerRing(tally: AnswerTally(right: 1, wrong: 0, notTried: 1), size: 26, showNumber: false),
    );
    expect(find.descendant(of: find.byType(AnswerRing), matching: find.byType(Text)), findsNothing);
  });

  testWidgets('an unmarked ring says only how many are answered', (tester) async {
    await show(
      tester,
      const AnswerRing(tally: AnswerTally(right: 1, wrong: 1, notTried: 3), marked: false, showNumber: false),
    );
    expect(find.bySemanticsLabel('2 of 5 answered'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('right')), findsNothing);
  });
}
