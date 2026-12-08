// Based on the Aura theme by Dalton Menezes (github.com/daltonmenezes/aura-theme,
// MIT). Values Aura doesn't have, and the light theme, are our own (see
// docs/superpowers/specs/2026-11-30-forui-aura-design.md).
import 'package:material_ui/material_ui.dart';

import 'palette.dart';

/// Aura Dark.
const auraDark = AppPalette(
  id: 'aura',
  name: 'Aura',
  brightness: Brightness.dark,
  background: Color(0xFF15141B),
  card: Color(0xFF1D1C25),
  border: Color(0xFF29263C),
  text: Color(0xFFEDECEE),
  mutedText: Color(0xFFA8A6B2),
  disabled: Color(0xFF6D6D6D),
  primary: Color(0xFFA277FF),
  onPrimary: Color(0xFF15141B),
  primaryText: Color(0xFFA47AFF), // #a277ff lightened to read in group boxes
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
const auraSoft = AppPalette(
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
  primaryText: Color(0xFF9E85D2), // #8464c6 lightened to read as text
  correct: Color(0xFF54C59F),
  correctText: Color(0xFF54C59F),
  wrong: Color(0xFFC55858),
  wrongText: Color(0xFFD17B7B), // #c55858 lightened to read as text
  flag: Color(0xFFC7A06F),
  hint: Color(0xFF6CB2C7),
  selected: Color(0xFF29263C),
  onStatus: Color(0xFF000000), // the dim red needs black to stay readable
);

/// Our light version of Aura.
const auraLight = AppPalette(
  id: 'aura-light',
  name: 'Aura Light',
  brightness: Brightness.light,
  background: Color(0xFFFAF9FC),
  card: Color(0xFFFFFFFF),
  border: Color(0xFFE3E0EE),
  text: Color(0xFF15141B),
  mutedText: Color(0xFF5B586A),
  disabled: Color(0xFFA9A6B5),
  primary: Color(0xFF6C47D9),
  onPrimary: Color(0xFFFFFFFF),
  primaryText: Color(0xFF6C47D9),
  correct: Color(0xFF0A7F5C),
  correctText: Color(0xFF097756),
  wrong: Color(0xFFC62F2F),
  wrongText: Color(0xFFC22E2E),
  flag: Color(0xFF9A5B00),
  hint: Color(0xFF0A6F90),
  selected: Color(0xFFECE7FB),
  onStatus: Color(0xFFFFFFFF),
);
