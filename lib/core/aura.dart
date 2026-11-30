import 'package:material_ui/material_ui.dart';

/// The colours of one theme. Based on the Aura theme by Dalton Menezes
/// (github.com/daltonmenezes/aura-theme, MIT). Values Aura doesn't have, and
/// the light theme, are our own (see the forui/Aura design doc).
class AuraPalette {
  const AuraPalette({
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

  /// Stored in settings for the dark styles; never change it once released.
  final String id;
  final String name;
  final Brightness brightness;

  final Color background;

  /// Cards and other raised surfaces.
  final Color card;
  final Color border;
  final Color text;

  /// Secondary text. Never Aura's grey, which is too faint to read.
  final Color mutedText;

  /// Disabled controls only, never text.
  final Color disabled;

  /// Buttons, selection and progress fills.
  final Color primary;
  final Color onPrimary;

  /// [primary] when used as text (lightened where the fill is too dim).
  final Color primaryText;

  /// Right answers: fills, borders and icons.
  final Color correct;
  final Color correctText;

  /// Wrong answers: fills, borders and icons.
  final Color wrong;
  final Color wrongText;

  /// Flags and warnings.
  final Color flag;

  /// Hints and information.
  final Color hint;

  /// Selected or highlighted rows.
  final Color selected;

  /// Text on a solid [correct] or [wrong] fill.
  final Color onStatus;

  bool get isDark => brightness == Brightness.dark;

  /// A light wash of a status colour over a card, used behind normal [text].
  Color tint(Color status) => Color.alphaBlend(status.withValues(alpha: isDark ? 0.16 : 0.10), card);
}

/// Aura Dark.
const auraDark = AuraPalette(
  id: 'aura',
  name: 'Aura',
  brightness: Brightness.dark,
  background: Color(0xFF15141B),
  card: Color(0xFF1D1C25),
  border: Color(0xFF29263C),
  text: Color(0xFFEDECEE),
  mutedText: Color(0xFF9E9CA8),
  disabled: Color(0xFF6D6D6D),
  primary: Color(0xFFA277FF),
  onPrimary: Color(0xFF15141B),
  primaryText: Color(0xFFA277FF),
  correct: Color(0xFF61FFCA),
  correctText: Color(0xFF61FFCA),
  wrong: Color(0xFFFF6767),
  wrongText: Color(0xFFFF6767),
  flag: Color(0xFFFFCA85),
  hint: Color(0xFF82E2FF),
  selected: Color(0xFF29263C),
  onStatus: Color(0xFF15141B),
);

/// Aura Dark Soft: dimmer accents and text.
const auraSoft = AuraPalette(
  id: 'aura-soft',
  name: 'Aura Soft',
  brightness: Brightness.dark,
  background: Color(0xFF15141B),
  card: Color(0xFF1D1C25),
  border: Color(0xFF29263C),
  text: Color(0xFFBDBDBD),
  mutedText: Color(0xFF9E9CA8),
  disabled: Color(0xFF6D6D6D),
  primary: Color(0xFF8464C6),
  onPrimary: Color(0xFFFFFFFF),
  primaryText: Color(0xFF9377CD), // #8464c6 lightened to read as text
  correct: Color(0xFF54C59F),
  correctText: Color(0xFF54C59F),
  wrong: Color(0xFFC55858),
  wrongText: Color(0xFFCB6969), // #c55858 lightened to read as text
  flag: Color(0xFFC7A06F),
  hint: Color(0xFF6CB2C7),
  selected: Color(0xFF29263C),
  onStatus: Color(0xFF000000), // the dim red needs black to stay readable
);

/// Our light version of Aura.
const auraLight = AuraPalette(
  id: 'aura-light',
  name: 'Aura Light',
  brightness: Brightness.light,
  background: Color(0xFFFAF9FC),
  card: Color(0xFFFFFFFF),
  border: Color(0xFFE3E0EE),
  text: Color(0xFF15141B),
  mutedText: Color(0xFF5F5C6E),
  disabled: Color(0xFFA9A6B5),
  primary: Color(0xFF6C47D9),
  onPrimary: Color(0xFFFFFFFF),
  primaryText: Color(0xFF6C47D9),
  correct: Color(0xFF0A7F5C),
  correctText: Color(0xFF0A7F5C),
  wrong: Color(0xFFC62F2F),
  wrongText: Color(0xFFC62F2F),
  flag: Color(0xFF9A5B00),
  hint: Color(0xFF0A6F90),
  selected: Color(0xFFECE7FB),
  onStatus: Color(0xFFFFFFFF),
);

/// The dark styles offered in Settings, in the order shown.
const darkStyles = [auraDark, auraSoft];

/// The palette in use: Aura Light in light mode, otherwise the chosen dark style.
AuraPalette paletteFor(Brightness brightness, String darkStyle) {
  if (brightness == Brightness.light) return auraLight;
  return darkStyle == auraSoft.id ? auraSoft : auraDark;
}
