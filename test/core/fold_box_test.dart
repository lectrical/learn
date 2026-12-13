import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:lectrical_learn/core/app_theme.dart';
import 'package:lectrical_learn/core/aura.dart';
import 'package:lectrical_learn/core/palette.dart';
import 'package:lectrical_learn/core/widgets/fold_box.dart';
import 'package:material_ui/material_ui.dart';

Future<void> show(WidgetTester tester, Widget box) => tester.pumpWidget(
  MaterialApp(
    theme: materialTheme(auraDark, desktop: false),
    home: AppTheme(
      desktop: false,
      child: Material(
        child: ListView(padding: const EdgeInsets.all(16), children: [box]),
      ),
    ),
  ),
);

void main() {
  testWidgets('folded with nothing chosen is one line that opens', (tester) async {
    var opened = 0;
    await show(
      tester,
      FoldBox(area: Area.coral, title: 'Topic', open: false, onOpen: () => opened++, children: const [Text('Fire')]),
    );
    expect(find.text('Any'), findsOneWidget);
    expect(find.text('Fire'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Topic: any'));
    await tester.pumpAndSettle();
    expect(opened, 1);
  });

  testWidgets('open shows its children under the heading', (tester) async {
    await show(
      tester,
      FoldBox(area: Area.coral, title: 'Topic', open: true, onOpen: () {}, children: const [Text('Fire')]),
    );
    expect(find.text('Topic'), findsOneWidget);
    expect(find.text('Fire'), findsOneWidget);
    expect(find.text('Any'), findsNothing);
    final box = tester.widget<DecoratedBox>(
      find.descendant(of: find.byType(FoldBox), matching: find.byType(DecoratedBox)).first,
    );
    expect((box.decoration as BoxDecoration).color, auraDark.wash(Area.coral));
  });

  testWidgets('folded with something chosen shows it under the heading, and the heading opens it', (tester) async {
    var opened = 0;
    await show(
      tester,
      FoldBox(
        area: Area.slate,
        title: 'Where in the book',
        open: false,
        onOpen: () => opened++,
        folded: const Text('Part 4'),
        children: const [Text('Part 5')],
      ),
    );
    expect(find.text('Part 4'), findsOneWidget);
    expect(find.text('Part 5'), findsNothing);
    expect(find.text('Any'), findsNothing);
    await tester.tap(find.text('Where in the book'));
    await tester.pumpAndSettle();
    expect(opened, 1);
  });

  testWidgets('the heading action can be tapped', (tester) async {
    var tapped = 0;
    await show(
      tester,
      FoldBox(
        area: Area.slate,
        title: 'Where in the book',
        open: true,
        onOpen: () {},
        action: FButton.icon(variant: .ghost, onPress: () => tapped++, child: const Icon(FLucideIcons.map)),
        children: const [Text('Part 5')],
      ),
    );
    await tester.tap(find.byIcon(FLucideIcons.map));
    await tester.pumpAndSettle();
    expect(tapped, 1);
  });

  testWidgets('it meets the tap target and label guidelines', (tester) async {
    final handle = tester.ensureSemantics();
    await show(
      tester,
      Column(
        children: [
          FoldBox(area: Area.coral, title: 'Topic', open: false, onOpen: () {}, children: const []),
          FoldBox(
            area: Area.pink,
            title: 'Your stats',
            open: false,
            onOpen: () {},
            folded: const Text('Wrong last time'),
            children: const [],
          ),
        ],
      ),
    );
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });
}
