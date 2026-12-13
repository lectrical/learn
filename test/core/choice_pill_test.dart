import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/core/app_theme.dart';
import 'package:lectrical_learn/core/aura.dart';
import 'package:lectrical_learn/core/widgets/app_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('a pill with a long label shrinks with … instead of overflowing', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: materialTheme(auraDark, desktop: true),
        home: AppTheme(
          desktop: true,
          child: Material(
            child: Center(
              child: SizedBox(
                width: 200,
                child: Wrap(
                  children: [
                    ChoicePill(label: 'BS 7671 Wiring Regulations (2382), a long name', selected: true, onPress: () {}),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(ButtonLabel), findsOneWidget);
  });
}
