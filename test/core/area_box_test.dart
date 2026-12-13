import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:lectrical_learn/core/app_theme.dart';
import 'package:lectrical_learn/core/aura.dart';
import 'package:lectrical_learn/core/palette.dart';
import 'package:lectrical_learn/core/widgets/area_box.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('a group box is washed and edged in its colour, with a heading and solid fields', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: materialTheme(auraDark, desktop: true),
        home: const AppTheme(
          desktop: true,
          child: Material(
            child: AreaBox(area: Area.pink, title: 'Help for the learner', children: [FTextField(hint: 'Hint')]),
          ),
        ),
      ),
    );

    expect(find.text('Help for the learner'), findsOneWidget);
    final box = tester.widget<DecoratedBox>(
      find.descendant(of: find.byType(AreaBox), matching: find.byType(DecoratedBox)).first,
    );
    final decoration = box.decoration as BoxDecoration;
    expect(decoration.color, auraDark.wash(Area.pink));
    expect((decoration.border! as Border).top.color, auraDark.area(Area.pink));
    expect(decoration.borderRadius, corners);

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.decoration!.filled, isTrue);
    expect(field.decoration!.fillColor, auraDark.background);

    final inside = tester.element(find.byType(FTextField));
    expect(inside.theme.switchStyle.trackColor.resolve({}), auraDark.offTrack);
  });

  for (final (name, deep) in [('mid', false), ('deep', true)]) {
    testWidgets('a $name shade box is filled with that shade, edged plainly, with a heading', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: materialTheme(auraDark, desktop: true),
          home: AppTheme(
            desktop: true,
            child: Material(
              child: ShadeBox(title: 'Look and feel', deep: deep, children: const [FTextField(hint: 'Hint')]),
            ),
          ),
        ),
      );

      expect(find.text('Look and feel'), findsOneWidget);
      expect(tester.getSemantics(find.text('Look and feel')), isSemantics(isHeader: true));
      final box = tester.widget<DecoratedBox>(
        find.descendant(of: find.byType(ShadeBox), matching: find.byType(DecoratedBox)).first,
      );
      final decoration = box.decoration as BoxDecoration;
      expect(decoration.color, deep ? auraDark.deepShade : auraDark.midShade);
      expect((decoration.border! as Border).top.color, auraDark.border);
      expect(decoration.borderRadius, corners);
      expect(tester.widget<TextField>(find.byType(TextField)).decoration!.fillColor, auraDark.background);
    });
  }
}
