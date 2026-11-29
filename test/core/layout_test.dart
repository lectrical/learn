import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/core/layout.dart';
import 'package:lectrical_learn/core/themes.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('numbers stay with their units', () {
    final nb = String.fromCharCode(0xA0);
    expect(keepUnitsTogether('a 230 V final circuit rated 32 A'), 'a 230${nb}V final circuit rated 32${nb}A');
    expect(keepUnitsTogether('0.4 s and 1.0 MΩ at 500 V d.c.'), '0.4${nb}s and 1.0${nb}MΩ at 500${nb}V d.c.');
    expect(keepUnitsTogether('up to 63 A with'), 'up to 63${nb}A with');
    // Not units: a word that only starts like one.
    expect(keepUnitsTogether('2 Amps 5 sections'), '2 Amps 5 sections');
  });

  testWidgets('page padding centres content on wide windows and keeps 16 px on phones', (tester) async {
    late EdgeInsets phone;
    late EdgeInsets window;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (c) {
      phone = pagePadding(c);
      return const SizedBox();
    })));
    tester.view.physicalSize = const Size(1280, 800);
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (c) {
      window = pagePadding(c);
      return const SizedBox();
    })));
    expect(phone.left, 16);
    expect(window.left, (1280 - readingWidth) / 2);
  });

  test('cards are flat with a light outline in every theme', () {
    for (final t in appThemes) {
      final theme = buildTheme(t, Brightness.light);
      expect(theme.cardTheme.elevation, 0);
      expect((theme.cardTheme.shape! as RoundedRectangleBorder).side.color, theme.colorScheme.outlineVariant);
    }
  });
}
