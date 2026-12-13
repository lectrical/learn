import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// All the colours of one theme, in light or dark. Read with
/// `context.colours`.
class AppPalette {
  const AppPalette({
    required this.id,
    required this.name,
    required this.brightness,
    required this.background,
    required this.card,
    required this.border,
    required this.text,
    required this.mutedText,
    required this.disabled,
    required this.primary,
    required this.onPrimary,
    required this.primaryText,
    required this.correct,
    required this.correctText,
    required this.wrong,
    required this.wrongText,
    required this.flag,
    required this.hint,
    required this.selected,
    required this.onStatus,
  });

  /// Different for every palette: the built theme is remembered by this id.
  final String id;
  final String name;
  final Brightness brightness;

  final Color background;

  /// Cards and other raised surfaces.
  final Color card;
  final Color border;
  final Color text;

  /// Secondary text. Still readable, so never a very faint grey.
  final Color mutedText;

  /// Disabled controls only, never text.
  final Color disabled;

  /// Buttons, selection and progress fills.
  final Color primary;
  final Color onPrimary;

  /// [primary] when used as text (changed where the fill is hard to read).
  final Color primaryText;

  /// Right answers: fills, borders and icons. Green in every theme.
  final Color correct;
  final Color correctText;

  /// Wrong answers: fills, borders and icons. Red in every theme.
  final Color wrong;
  final Color wrongText;

  /// Flags and warnings. Amber in every theme.
  final Color flag;

  /// Hints and information. Blue in every theme.
  final Color hint;

  /// Selected or highlighted rows.
  final Color selected;

  /// Text on a solid [correct] or [wrong] fill.
  final Color onStatus;

  bool get isDark => brightness == Brightness.dark;

  /// A light wash of a status colour over a card, used behind normal [text].
  Color tint(Color status) => tintOver(card, status, isDark: isDark);

  /// The colour of a group box and its border.
  Color area(Area a) => isDark ? a.dark : a.light;

  /// What fills a group box.
  Color wash(Area a) => washOver(background, a, isDark: isDark);

  /// The most shaded column of a screen split into columns. The least shaded
  /// is [background].
  Color get deepShade => shadeOver(background, 0.07, isDark: isDark);

  /// A column between [deepShade] and [background].
  Color get midShade => shadeOver(background, 0.035, isDark: isDark);

  /// The track of a switch that is off, inside a group box.
  Color get offTrack => Color.lerp(mutedText, background, 0.4)!;

  /// The chosen row in a shaded column.
  Color picked(Color shade) => pickedOver(shade, primary);
}

/// The colours that group things, the same in every theme. Never green, red,
/// amber or blue: those mean right, wrong, flag and hint.
enum Area {
  violet(light: Color(0xFF6C47D9), dark: Color(0xFFA277FF)),
  pink(light: Color(0xFFB02A74), dark: Color(0xFFFF85C8)),
  coral(light: Color(0xFFA94E2A), dark: Color(0xFFE89A7B)),
  slate(light: Color(0xFF52638C), dark: Color(0xFF95A6CC));

  const Area({required this.light, required this.dark});

  final Color light;
  final Color dark;
}

/// The wash of a group box in [area]'s colour over the page [background].
Color washOver(Color background, Area area, {required bool isDark}) => Color.alphaBlend(
  (isDark ? area.dark : area.light).withValues(alpha: isDark ? 0.15 : 0.10),
  background,
);

/// [background] made a little darker (light themes) or lighter (dark themes).
Color shadeOver(Color background, double strength, {required bool isDark}) => Color.alphaBlend(
  (isDark ? const Color(0xFFFFFFFF) : const Color(0xFF000000)).withValues(alpha: strength),
  background,
);

/// A chosen row: [primary] washed over the column's [shade].
Color pickedOver(Color shade, Color primary) => Color.alphaBlend(primary.withValues(alpha: 0.16), shade);

/// A light wash of [status] over [card].
Color tintOver(Color card, Color status, {required bool isDark}) =>
    Color.alphaBlend(status.withValues(alpha: isDark ? 0.16 : 0.10), card);

/// How easily [a] can be read on [b]: 1 (not at all) to 21 (black on white).
/// 4.5 is the usual minimum for text.
double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

/// [colour], or the nearest lighter or darker shade of it that can be read on
/// all the [backgrounds].
Color readable(Color colour, List<Color> backgrounds) {
  const white = Color(0xFFFFFFFF), black = Color(0xFF000000);
  double worst(Color c) => [for (final b in backgrounds) contrast(c, b)].reduce(min);
  final target = worst(white) > worst(black) ? white : black;
  for (var step = 0; step < 50; step++) {
    final shade = Color.lerp(colour, target, step / 50)!;
    if (worst(shade) >= 4.5) return shade;
  }
  return target;
}
