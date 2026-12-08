import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:lectrical_learn/core/app.dart';
import 'package:lectrical_learn/core/app_theme.dart';
import 'package:lectrical_learn/core/aura.dart';
import 'package:lectrical_learn/core/palette.dart';
import 'package:lectrical_learn/core/settings.dart';
import 'package:lectrical_learn/core/themes.dart';
import 'package:lectrical_learn/modules/mcq/learn/mcq_settings_screen.dart';
import 'package:lectrical_learn/modules/mcq/learn/theme_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/app_harness.dart';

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

  test('the themes on offer, in order', () {
    expect(
      [for (final t in themes) t.name],
      [
        'Aura',
        'Aura Soft',
        'Modern Minimal',
        'Violet Bloom',
        'Mocha Mousse',
        'Catppuccin',
        'Graphite',
        'Perpetuity',
        'Cosmic Night',
      ],
    );
  });

  test('every theme has its own light and dark colours', () {
    for (final t in themes) {
      expect(t.light.isDark, isFalse, reason: t.name);
      expect(t.dark.isDark, isTrue, reason: t.name);
    }
    expect({for (final t in themes) t.id}, hasLength(themes.length));
    // The forui theme is remembered by palette id, so no two may share one.
    expect({for (final p in allPalettes) p.id}, hasLength(allPalettes.length));
    expect(allPalettes, hasLength(themes.length * 2 - 1), reason: 'the two Auras share Aura Light');
  });

  test('tweakcn colours that were already readable are kept exactly', () {
    final cosmic = themeFor('cosmic-night');
    expect(cosmic.dark.background, const Color(0xFF0F0F1A));
    expect(cosmic.dark.card, const Color(0xFF1A1A2E));
    expect(cosmic.dark.primary, const Color(0xFFA48FFF));
    expect(cosmic.light.primary, const Color(0xFF6E56CF));
    expect(themeFor('mocha-mousse').light.background, const Color(0xFFF1F0E5));
    expect(themeFor('perpetuity').dark.text, const Color(0xFF4DE8E8));
  });

  test('every text pair is readable in every theme', () {
    for (final p in allPalettes) {
      final name = '${p.name} ${p.brightness.name}';
      void ok(Color fg, Color bg, String what) =>
          expect(contrast(fg, bg), greaterThanOrEqualTo(4.5), reason: '$name: $what');
      for (final (bg, where) in [(p.background, 'page'), (p.card, 'card')]) {
        ok(p.text, bg, 'text on $where');
        ok(p.mutedText, bg, 'muted on $where');
        ok(p.primaryText, bg, 'primary text on $where');
        ok(p.correctText, bg, 'correct text on $where');
        ok(p.wrongText, bg, 'wrong text on $where');
        for (final s in [p.correct, p.wrong, p.flag, p.hint]) {
          expect(contrast(s, bg), greaterThanOrEqualTo(3), reason: '$name: icon $s on $where');
        }
      }
      ok(p.text, p.selected, 'text on selected');
      ok(p.onPrimary, p.primary, 'on primary');
      for (final s in [p.correct, p.wrong, p.flag, p.hint]) {
        ok(p.text, p.tint(s), 'text on tint $s');
        ok(p.mutedText, p.tint(s), 'muted on tint $s');
      }
      ok(p.onStatus, p.correct, 'on correct');
      ok(p.onStatus, p.wrong, 'on wrong');
      ok(p.onStatus, p.flag, 'icon on flag');
    }
  });

  test('answer colours keep one meaning in every theme', () {
    double hue(Color c) => HSVColor.fromColor(c).hue;
    for (final p in allPalettes) {
      final name = '${p.name} ${p.brightness.name}';
      expect(hue(p.correct), inInclusiveRange(140, 175), reason: '$name: right is green');
      expect(min(hue(p.wrong), 360 - hue(p.wrong)), lessThan(10), reason: '$name: wrong is red');
      expect(hue(p.flag), inInclusiveRange(25, 45), reason: '$name: flag is amber');
      expect(hue(p.hint), inInclusiveRange(185, 205), reason: '$name: hint is blue');
    }
  });

  test('text is readable on every group box and shaded column in every theme', () {
    final faint = <String>[];
    for (final p in allPalettes) {
      void check(Color bg, String where, List<(Color, String, double)> pairs) {
        for (final (fg, what, least) in pairs) {
          final got = contrast(fg, bg);
          if (got < least) faint.add('${p.id}: $what on $where is ${got.toStringAsFixed(2)}');
        }
      }

      final words = [(p.text, 'text', 4.5), (p.mutedText, 'muted', 4.5), (p.wrong, 'wrong icon', 3.0)];
      final all = [
        ...words,
        (p.primaryText, 'primary text', 4.5),
        (p.correctText, 'correct text', 4.5),
        (p.wrongText, 'wrong text', 4.5),
      ];
      for (final a in Area.values) {
        check(p.wash(a), '${a.name} box', all);
      }
      for (final (shade, name) in [(p.deepShade, 'deep shade'), (p.midShade, 'middle shade')]) {
        check(shade, name, all);
        // A chosen row holds words and small icons only.
        check(p.picked(shade), 'picked on $name', [...words, (p.primaryText, 'tick icon', 3.0)]);
      }
    }
    expect(faint, isEmpty);
  });

  test('group colours look unlike each other and unlike the answer colours', () {
    double hue(Color c) => HSVColor.fromColor(c).hue;
    double apart(Color a, Color b) {
      final d = (hue(a) - hue(b)).abs();
      return min(d, 360 - d);
    }

    for (final p in allPalettes) {
      for (final a in Area.values) {
        final name = '${p.id} ${a.name}';
        for (final b in Area.values.skip(a.index + 1)) {
          expect(apart(p.area(a), p.area(b)), greaterThanOrEqualTo(30), reason: '$name and ${b.name}');
        }
        for (final s in [p.correct, p.wrong, p.flag, p.hint]) {
          expect(apart(p.area(a), s), greaterThanOrEqualTo(10), reason: '$name and $s');
        }
      }
    }
  });

  test('boxes and shaded columns stand apart from the page in every theme', () {
    for (final p in allPalettes) {
      expect({for (final a in Area.values) p.wash(a), p.background}, hasLength(5), reason: p.id);
      expect({p.deepShade, p.midShade, p.background}, hasLength(3), reason: p.id);
      for (final s in [p.deepShade, p.midShade]) {
        expect(p.picked(s), isNot(s), reason: p.id);
      }
    }
  });

  test('a switch that is off can still be seen in every group box', () {
    for (final p in allPalettes) {
      // forui's knob: the page colour in light themes, the text colour in dark ones.
      final knob = p.isDark ? p.text : p.background;
      expect(contrast(knob, p.offTrack), greaterThanOrEqualTo(1.5), reason: '${p.id}: knob');
      for (final a in Area.values) {
        expect(contrast(p.offTrack, p.wash(a)), greaterThanOrEqualTo(1.5), reason: '${p.id} ${a.name}');
      }
    }
  });

  test('readable leaves good colours alone and fixes faint ones', () {
    const white = Color(0xFFFFFFFF), black = Color(0xFF000000);
    expect(readable(black, [white]), black);
    final darker = readable(const Color(0xFFCCCCCC), [white]);
    expect(contrast(darker, white), inInclusiveRange(4.5, 5.2));
    final lighter = readable(const Color(0xFF444444), [black]);
    expect(contrast(lighter, black), inInclusiveRange(4.5, 5.2));
  });

  test('text uses normal line spacing at every size', () {
    for (final desktop in [false, true]) {
      final t = foruiTheme(auraDark, desktop: desktop).typography;
      for (final face in [t.body, t.display]) {
        for (final style in [face.xs, face.sm, face.md, face.lg, face.xl, face.xl2, face.xl3]) {
          expect(style.height, inInclusiveRange(1.2, 1.45), reason: 'size ${style.fontSize}');
        }
      }
    }
  });

  test('the theme defaults to Aura and is remembered', () async {
    final s = await settingsWith({});
    expect(s.theme, 'aura');
    await s.setTheme('graphite');
    expect(SettingsRepository(await SharedPreferences.getInstance(), MemorySecretStore()).theme, 'graphite');
  });

  test('a dark style chosen before themes existed is kept', () async {
    expect((await settingsWith({'darkStyle': 'aura-soft'})).theme, 'aura-soft');
    expect((await settingsWith({'darkStyle': 'aura-soft', 'theme': 'catppuccin'})).theme, 'catppuccin');
  });

  test('an unknown theme falls back to Aura', () {
    expect(themeFor('gone'), same(themes.first));
    expect(themes.first.dark, same(auraDark));
    expect(themes.first.light, same(auraLight));
    expect(themeFor('aura-soft').dark, same(auraSoft));
    expect(themeFor('aura-soft').light, same(auraLight));
  });

  testWidgets('System appearance follows the platform into the chosen theme', (tester) async {
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    final settings = await settingsWith({'theme': 'violet-bloom'});
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpWidget(
      ProviderScope(overrides: [settingsProvider.overrideWithValue(settings)], child: const LectricalApp()),
    );
    await tester.pumpAndSettle();
    BuildContext ctx() => tester.element(find.byType(Navigator).first);
    expect(FTheme.of(ctx()).colors.background, themeFor('violet-bloom').dark.background);
    expect(ctx().colours, same(themeFor('violet-bloom').dark));
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpAndSettle();
    expect(ctx().colours, same(themeFor('violet-bloom').light));
  });

  testWidgets('the app switches theme straight away', (tester) async {
    final settings = await settingsWith({'themeMode': 'dark'});
    await tester.pumpWidget(
      ProviderScope(overrides: [settingsProvider.overrideWithValue(settings)], child: const LectricalApp()),
    );
    await tester.pumpAndSettle();
    BuildContext ctx() => tester.element(find.byType(Navigator).first);
    expect(ctx().colours, same(auraDark));
    await settings.setTheme('mocha-mousse');
    await tester.pumpAndSettle();
    expect(ctx().colours, same(themeFor('mocha-mousse').dark));
    await settings.setThemeMode(ThemeMode.light);
    await tester.pumpAndSettle();
    expect(ctx().colours, same(themeFor('mocha-mousse').light));
  });

  testWidgets('Settings lists every theme with a preview, in light and dark', (tester) async {
    usePhoneScreen(tester);
    final h = (await tester.runAsync(Harness.create))!;
    await tester.pumpWidget(h.app('/mcq/settings'));
    await settle(tester);
    for (final mode in ['dark', 'light']) {
      await tapVisible(tester, find.byKey(Key('appearance-$mode')));
      await settle(tester);
      expect(h.settings.themeMode.name, mode);
      for (final t in themes) {
        final tile = find.byKey(Key('theme-${t.id}'));
        await tester.ensureVisible(tile);
        final preview = tester.widget<ThemePreview>(find.descendant(of: tile, matching: find.byType(ThemePreview)));
        expect(preview.palette, same(mode == 'dark' ? t.dark : t.light));
      }
    }
    await tapVisible(tester, find.byKey(const Key('theme-catppuccin')));
    await settle(tester);
    expect(h.settings.theme, 'catppuccin');
    expect(tester.element(find.byType(McqSettingsScreen)).colours, same(themeFor('catppuccin').light));
    await unmount(tester);
  });

  testWidgets('Settings leads to the theme licences', (tester) async {
    usePhoneScreen(tester);
    final h = (await tester.runAsync(Harness.create))!;
    await tester.pumpWidget(h.app('/mcq/settings'));
    await settle(tester);
    await tapVisible(tester, find.byKey(const Key('theme-credits')));
    await settle(tester);
    for (final words in ['Copyright (c) 2021 - * Dalton Menezes', 'Copyright (c) 2021 Catppuccin', 'Apache License']) {
      expect(find.textContaining(words, skipOffstage: false), findsWidgets, reason: words);
    }
    await unmount(tester);
  });
}
