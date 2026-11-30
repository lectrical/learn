import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:lectrical_learn/core/app.dart';
import 'package:lectrical_learn/core/app_theme.dart';
import 'package:lectrical_learn/core/aura.dart';
import 'package:lectrical_learn/core/settings.dart';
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
  test('the spec palette values are used', () {
    expect(auraDark.background, const Color(0xFF15141B));
    expect(auraDark.primary, const Color(0xFFA277FF));
    expect(auraDark.correct, const Color(0xFF61FFCA));
    expect(auraDark.wrong, const Color(0xFFFF6767));
    expect(auraSoft.primary, const Color(0xFF8464C6));
    expect(auraSoft.text, const Color(0xFFBDBDBD));
    expect(auraLight.background, const Color(0xFFFAF9FC));
    expect(auraLight.primary, const Color(0xFF6C47D9));
  });

  test('every text pair is readable in every theme', () {
    for (final p in [auraDark, auraSoft, auraLight]) {
      void ok(Color fg, Color bg, String what) =>
          expect(contrast(fg, bg), greaterThanOrEqualTo(4.5), reason: '${p.name}: $what');
      for (final (bg, where) in [(p.background, 'page'), (p.card, 'card')]) {
        ok(p.text, bg, 'text on $where');
        ok(p.mutedText, bg, 'muted on $where');
        ok(p.primaryText, bg, 'primary text on $where');
        ok(p.correctText, bg, 'correct text on $where');
        ok(p.wrongText, bg, 'wrong text on $where');
      }
      ok(p.onPrimary, p.primary, 'on primary');
      for (final s in [p.correct, p.wrong, p.flag, p.hint]) {
        ok(p.text, p.tint(s), 'text on tint $s');
      }
      ok(p.onStatus, p.correct, 'on correct');
      ok(p.onStatus, p.wrong, 'on wrong');
    }
  });

  test('dark style picks the dark palette; light is always Aura Light', () {
    expect(paletteFor(Brightness.dark, 'aura'), same(auraDark));
    expect(paletteFor(Brightness.dark, 'aura-soft'), same(auraSoft));
    expect(paletteFor(Brightness.dark, 'unknown'), same(auraDark));
    expect(paletteFor(Brightness.light, 'aura-soft'), same(auraLight));
  });

  test('dark style defaults to aura, persists, and the old appTheme is ignored', () async {
    final s = await settingsWith({'appTheme': 'teal'});
    expect(s.darkStyle, 'aura');
    await s.setDarkStyle('aura-soft');
    expect(SettingsRepository(await SharedPreferences.getInstance(), MemorySecretStore()).darkStyle, 'aura-soft');
  });

  testWidgets('System appearance follows the platform into the chosen dark style', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    final settings = await settingsWith({'darkStyle': 'aura-soft'});
    await tester.pumpWidget(ProviderScope(overrides: [settingsProvider.overrideWithValue(settings)], child: const LectricalApp()));
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(Navigator).first);
    expect(FTheme.of(context).colors.background, auraSoft.background);
    expect(context.colours, same(auraSoft));
  });

  testWidgets('the app switches palette straight away', (tester) async {
    final settings = await settingsWith({'themeMode': 'dark'});
    await tester.pumpWidget(ProviderScope(overrides: [settingsProvider.overrideWithValue(settings)], child: const LectricalApp()));
    await tester.pumpAndSettle();
    BuildContext ctx() => tester.element(find.byType(Navigator).first);
    expect(ctx().colours, same(auraDark));
    await settings.setDarkStyle('aura-soft');
    await tester.pumpAndSettle();
    expect(ctx().colours, same(auraSoft));
    await settings.setThemeMode(ThemeMode.light);
    await tester.pumpAndSettle();
    expect(ctx().colours, same(auraLight));
  });

  testWidgets('Settings offers Appearance and Dark style', (tester) async {
    usePhoneScreen(tester);
    final h = (await tester.runAsync(Harness.create))!;
    await tester.pumpWidget(h.app('/mcq/settings'));
    await settle(tester);
    await tapVisible(tester, find.byKey(const Key('appearance-dark')));
    await settle(tester);
    expect(h.settings.themeMode, ThemeMode.dark);
    await tapVisible(tester, find.byKey(const Key('dark-style-aura-soft')));
    await settle(tester);
    expect(h.settings.darkStyle, 'aura-soft');
    await tapVisible(tester, find.byKey(const Key('appearance-light')));
    await settle(tester);
    expect(h.settings.themeMode, ThemeMode.light);
    expect(find.byKey(const Key('dark-style-aura')), findsNothing);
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
