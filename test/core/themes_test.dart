import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/core/app.dart';
import 'package:lectrical_learn/core/settings.dart';
import 'package:lectrical_learn/core/themes.dart';
import 'package:lectrical_learn/modules/mcq/learn/mcq_settings_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/app_harness.dart';
import '../modules/mcq/learn/practice_flow_test.dart' show startPractice;

/// WCAG contrast ratio between two colours.
double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

Future<SettingsRepository> settingsWith(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  return SettingsRepository(await SharedPreferences.getInstance(), MemorySecretStore());
}

void main() {
  test('all six themes are offered', () {
    expect(appThemes.map((t) => t.name), [
      'Electric blue',
      'Charcoal and amber',
      'Teal',
      'Indigo',
      'Slate and sky',
      'Amber',
    ]);
    expect(appThemes.map((t) => t.id).toSet().length, appThemes.length);
  });

  test('every theme is readable in light and dark', () {
    for (final t in appThemes) {
      for (final b in Brightness.values) {
        final theme = buildTheme(t, b);
        final s = theme.colorScheme;
        expect(contrast(s.primary, s.onPrimary), greaterThanOrEqualTo(4.5), reason: '${t.name} $b primary');
        expect(contrast(theme.appBarTheme.backgroundColor!, theme.appBarTheme.foregroundColor!), greaterThanOrEqualTo(4.5),
            reason: '${t.name} $b app bar');
        expect(contrast(s.surface, s.onSurface), greaterThanOrEqualTo(7), reason: '${t.name} $b text');
      }
    }
  });

  test('the theme setting defaults to electric blue and persists', () async {
    final s = await settingsWith({});
    expect(s.themeId, 'blue');
    expect(themeById(s.themeId).name, 'Electric blue');
    await s.setThemeId('teal');
    final again = SettingsRepository(await SharedPreferences.getInstance(), MemorySecretStore());
    expect(again.themeId, 'teal');
    expect(themeById('no-such-theme').id, 'blue');
  });

  testWidgets('the app uses the chosen theme and changes straight away', (tester) async {
    final settings = await settingsWith({'appTheme': 'indigo'});
    await tester.pumpWidget(ProviderScope(overrides: [settingsProvider.overrideWithValue(settings)], child: const LectricalApp()));
    await tester.pumpAndSettle();
    MaterialApp app() => tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app().theme!.colorScheme.primary, const Color(0xFF534AB7));
    await settings.setThemeId('teal');
    await tester.pumpAndSettle();
    expect(app().theme!.colorScheme.primary, const Color(0xFF0F6E56));
  });

  testWidgets('settings lists the themes and choosing one saves it', (tester) async {
    usePhoneScreen(tester);
    final h = (await tester.runAsync(Harness.create))!;
    await tester.pumpWidget(h.app('/mcq/settings'));
    await settle(tester);
    for (final t in appThemes) {
      expect(find.text(t.name), findsOneWidget);
    }
    await tester.tap(find.byKey(const Key('theme-slate')));
    await settle(tester);
    expect(h.settings.themeId, 'slate');
    expect(find.byType(McqSettingsScreen), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('session app bar follows the theme, not the bank colour', (tester) async {
    usePhoneScreen(tester);
    final h = (await tester.runAsync(Harness.create))!;
    final id = await tester.runAsync(() => startPractice(h, ['q-7f3a2c9e']));
    await tester.pumpWidget(h.app('/mcq/session/$id'));
    await settle(tester);
    final bar = tester.widget<AppBar>(find.byType(AppBar));
    expect(bar.backgroundColor, isNull);
    await unmount(tester);
  });
}
