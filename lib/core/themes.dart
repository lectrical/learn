import 'package:material_ui/material_ui.dart';

import 'aura.dart';
import 'palette.dart';

/// A theme the user can pick in Settings, with its light and dark colours.
class ColourTheme {
  const ColourTheme({required this.id, required this.name, required this.light, required this.dark});

  /// Stored in settings; never change it once released.
  final String id;
  final String name;
  final AppPalette light;
  final AppPalette dark;
}

/// The themes offered in Settings, in the order shown. The first is the
/// default.
///
/// Aura is in aura.dart. The others are from tweakcn (github.com/jnsahaj/tweakcn,
/// Apache 2.0), with some shades changed so that all text is readable. The
/// licences are in assets/licences and shown in Settings > Theme credits.
final List<ColourTheme> themes = [
  const ColourTheme(id: 'aura', name: 'Aura', light: auraLight, dark: auraDark),
  const ColourTheme(id: 'aura-soft', name: 'Aura Soft', light: auraLight, dark: auraSoft),
  _tweakcn(
    'modern-minimal',
    'Modern Minimal',
    light: const _Colours(
      background: Color(0xFFFFFFFF),
      card: Color(0xFFFFFFFF),
      border: Color(0xFFE5E7EB),
      text: Color(0xFF333333),
      mutedText: Color(0xFF6B7280),
      primary: Color(0xFF3B82F6),
      onPrimary: Color(0xFFFFFFFF),
      selected: Color(0xFFF9FAFB),
    ),
    dark: const _Colours(
      background: Color(0xFF171717),
      card: Color(0xFF262626),
      border: Color(0xFF404040),
      text: Color(0xFFE5E5E5),
      mutedText: Color(0xFFA3A3A3),
      primary: Color(0xFF3B82F6),
      onPrimary: Color(0xFFFFFFFF),
      selected: Color(0xFF1F1F1F),
    ),
  ),
  _tweakcn(
    'violet-bloom',
    'Violet Bloom',
    light: const _Colours(
      background: Color(0xFFFDFDFD),
      card: Color(0xFFFDFDFD),
      border: Color(0xFFE7E7EE),
      text: Color(0xFF000000),
      mutedText: Color(0xFF525252),
      primary: Color(0xFF7033FF),
      onPrimary: Color(0xFFFFFFFF),
      selected: Color(0xFFF5F5F5),
    ),
    dark: const _Colours(
      background: Color(0xFF1A1B1E),
      card: Color(0xFF222327),
      border: Color(0xFF33353A),
      text: Color(0xFFF0F0F0),
      mutedText: Color(0xFFA0A0A0),
      primary: Color(0xFF8C5CFF),
      onPrimary: Color(0xFFFFFFFF),
      selected: Color(0xFF2A2C33),
    ),
  ),
  _tweakcn(
    'mocha-mousse',
    'Mocha Mousse',
    light: const _Colours(
      background: Color(0xFFF1F0E5),
      card: Color(0xFFF1F0E5),
      border: Color(0xFFBAAB92),
      text: Color(0xFF56453F),
      mutedText: Color(0xFF8A655A),
      primary: Color(0xFFA37764),
      onPrimary: Color(0xFFFFFFFF),
      selected: Color(0xFFE4C7B8),
    ),
    dark: const _Colours(
      background: Color(0xFF2D2521),
      card: Color(0xFF3C332E),
      border: Color(0xFF56453F),
      text: Color(0xFFF1F0E5),
      mutedText: Color(0xFFC5AA9B),
      primary: Color(0xFFC39E88),
      onPrimary: Color(0xFF2D2521),
      selected: Color(0xFF56453F),
    ),
  ),
  _tweakcn(
    'catppuccin',
    'Catppuccin',
    light: const _Colours(
      background: Color(0xFFEFF1F5),
      card: Color(0xFFFFFFFF),
      border: Color(0xFFBCC0CC),
      text: Color(0xFF4C4F69),
      mutedText: Color(0xFF6C6F85),
      primary: Color(0xFF8839EF),
      onPrimary: Color(0xFFFFFFFF),
      selected: Color(0xFFDCE0E8),
    ),
    dark: const _Colours(
      background: Color(0xFF181825),
      card: Color(0xFF1E1E2E),
      border: Color(0xFF313244),
      text: Color(0xFFCDD6F4),
      mutedText: Color(0xFFA6ADC8),
      primary: Color(0xFFCBA6F7),
      onPrimary: Color(0xFF1E1E2E),
      selected: Color(0xFF292C3C),
    ),
  ),
  _tweakcn(
    'graphite',
    'Graphite',
    light: const _Colours(
      background: Color(0xFFF0F0F0),
      card: Color(0xFFF5F5F5),
      border: Color(0xFFD0D0D0),
      text: Color(0xFF333333),
      mutedText: Color(0xFF666666),
      primary: Color(0xFF606060),
      onPrimary: Color(0xFFFFFFFF),
      selected: Color(0xFFD9D9D9),
    ),
    dark: const _Colours(
      background: Color(0xFF1A1A1A),
      card: Color(0xFF202020),
      border: Color(0xFF353535),
      text: Color(0xFFD9D9D9),
      mutedText: Color(0xFF808080),
      primary: Color(0xFFA0A0A0),
      onPrimary: Color(0xFF1A1A1A),
      selected: Color(0xFF2A2A2A),
    ),
  ),
  _tweakcn(
    'perpetuity',
    'Perpetuity',
    light: const _Colours(
      background: Color(0xFFE8F0F0),
      card: Color(0xFFF2F7F7),
      border: Color(0xFFCDE0E2),
      text: Color(0xFF0A4A55),
      mutedText: Color(0xFF427A7E),
      primary: Color(0xFF06858E),
      onPrimary: Color(0xFFFFFFFF),
      selected: Color(0xFFE0EAEA),
    ),
    dark: const _Colours(
      background: Color(0xFF0A1A20),
      card: Color(0xFF0C2025),
      border: Color(0xFF164955),
      text: Color(0xFF4DE8E8),
      mutedText: Color(0xFF36A5A5),
      primary: Color(0xFF4DE8E8),
      onPrimary: Color(0xFF0A1A20),
      selected: Color(0xFF0F3039),
    ),
  ),
  _tweakcn(
    'cosmic-night',
    'Cosmic Night',
    light: const _Colours(
      background: Color(0xFFF5F5FF),
      card: Color(0xFFFFFFFF),
      border: Color(0xFFE0E0F0),
      text: Color(0xFF2A2A4A),
      mutedText: Color(0xFF6C6C8A),
      primary: Color(0xFF6E56CF),
      onPrimary: Color(0xFFFFFFFF),
      selected: Color(0xFFF0F0FA),
    ),
    dark: const _Colours(
      background: Color(0xFF0F0F1A),
      card: Color(0xFF1A1A2E),
      border: Color(0xFF303052),
      text: Color(0xFFE2E2F5),
      mutedText: Color(0xFFA0A0C0),
      primary: Color(0xFFA48FFF),
      onPrimary: Color(0xFF0F0F1A),
      selected: Color(0xFF222244),
    ),
  ),
];

/// Every palette of every theme, once each.
final List<AppPalette> allPalettes = {
  for (final t in themes) ...[t.light, t.dark],
}.toList();

/// The theme with this id, or the default if there isn't one.
ColourTheme themeFor(String id) => themes.firstWhere((t) => t.id == id, orElse: () => themes.first);

/// The colours taken from tweakcn. The rest are worked out in [_palette].
class _Colours {
  const _Colours({
    required this.background,
    required this.card,
    required this.border,
    required this.text,
    required this.mutedText,
    required this.primary,
    required this.onPrimary,
    required this.selected,
  });

  final Color background;
  final Color card;
  final Color border;
  final Color text;
  final Color mutedText;
  final Color primary;
  final Color onPrimary;
  final Color selected;
}

ColourTheme _tweakcn(String id, String name, {required _Colours light, required _Colours dark}) => ColourTheme(
  id: id,
  name: name,
  light: _palette('$id-light', name, light, auraLight),
  dark: _palette('$id-dark', name, dark, auraDark),
);

/// A full palette from tweakcn's colours. Answer, flag and hint colours come
/// from [status], so they mean the same in every theme. Anything too faint to
/// read is lightened or darkened until it passes.
AppPalette _palette(String id, String name, _Colours c, AppPalette status) {
  final surfaces = [c.background, c.card];
  final correct = readable(status.correct, surfaces);
  final wrong = readable(status.wrong, surfaces);
  final flag = readable(status.flag, surfaces);
  final hint = readable(status.hint, surfaces);
  final primary = readable(c.primary, [c.onPrimary]);
  final tints = [
    for (final s in [correct, wrong, flag, hint, primary]) tintOver(c.card, s, isDark: status.isDark),
  ];
  // Group boxes, shaded columns and the chosen row in them.
  final shades = [
    for (final strength in [0.07, 0.035]) shadeOver(c.background, strength, isDark: status.isDark),
  ];
  final groups = [
    for (final a in Area.values) washOver(c.background, a, isDark: status.isDark),
    ...shades,
  ];
  final rows = [for (final s in shades) pickedOver(s, primary)];
  return AppPalette(
    id: id,
    name: name,
    brightness: status.brightness,
    background: c.background,
    card: c.card,
    border: c.border,
    text: readable(c.text, [...surfaces, c.selected, ...tints, ...groups, ...rows]),
    mutedText: readable(c.mutedText, [...surfaces, ...tints, ...groups, ...rows]),
    disabled: Color.lerp(c.mutedText, c.background, 0.4)!,
    primary: primary,
    onPrimary: c.onPrimary,
    primaryText: readable(primary, [...surfaces, ...groups]),
    correct: correct,
    correctText: readable(correct, [...surfaces, ...groups]),
    wrong: wrong,
    wrongText: readable(wrong, [...surfaces, ...groups]),
    flag: flag,
    hint: hint,
    selected: c.selected,
    onStatus: status.onStatus,
  );
}
