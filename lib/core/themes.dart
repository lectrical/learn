import 'package:material_ui/material_ui.dart';

/// The colours of one theme, for light and dark mode. Green for correct and
/// red for wrong are the same in every theme (see `AnswerColours`).
class AppThemeDef {
  const AppThemeDef({
    required this.id,
    required this.name,
    required this.light,
    required this.dark,
  });

  /// Stored in settings; never change it once released.
  final String id;
  final String name;
  final ThemeColours light;
  final ThemeColours dark;
}

class ThemeColours {
  const ThemeColours({
    required this.primary,
    required this.onPrimary,
    required this.bar,
    required this.onBar,
    this.surface,
    this.onSurface,
  });

  /// Buttons, selection and progress.
  final Color primary;
  final Color onPrimary;

  /// The app bar at the top of every screen.
  final Color bar;
  final Color onBar;

  /// Page background and text, when the theme sets its own.
  final Color? surface;
  final Color? onSurface;
}

const defaultThemeId = 'blue';

/// Every theme the learner can pick in Settings, in the order shown.
const appThemes = <AppThemeDef>[
  AppThemeDef(
    id: 'blue',
    name: 'Electric blue',
    light: ThemeColours(primary: Color(0xFF185FA5), onPrimary: Colors.white, bar: Color(0xFF185FA5), onBar: Colors.white),
    dark: ThemeColours(primary: Color(0xFF85B7EB), onPrimary: Color(0xFF042C53), bar: Color(0xFF0C447C), onBar: Color(0xFFE6F1FB)),
  ),
  AppThemeDef(
    id: 'charcoal',
    name: 'Charcoal and amber',
    light: ThemeColours(primary: Color(0xFF2C2C2A), onPrimary: Color(0xFFFAC775), bar: Color(0xFF2C2C2A), onBar: Color(0xFFFAC775)),
    dark: ThemeColours(primary: Color(0xFFFAC775), onPrimary: Color(0xFF2C2C2A), bar: Color(0xFF2C2C2A), onBar: Color(0xFFFAC775)),
  ),
  AppThemeDef(
    id: 'teal',
    name: 'Teal',
    light: ThemeColours(primary: Color(0xFF0F6E56), onPrimary: Colors.white, bar: Color(0xFF0F6E56), onBar: Colors.white),
    dark: ThemeColours(primary: Color(0xFF5DCAA5), onPrimary: Color(0xFF04342C), bar: Color(0xFF085041), onBar: Color(0xFFE1F5EE)),
  ),
  AppThemeDef(
    id: 'indigo',
    name: 'Indigo',
    light: ThemeColours(primary: Color(0xFF534AB7), onPrimary: Colors.white, bar: Color(0xFF534AB7), onBar: Colors.white),
    dark: ThemeColours(primary: Color(0xFFAFA9EC), onPrimary: Color(0xFF26215C), bar: Color(0xFF3C3489), onBar: Color(0xFFEEEDFE)),
  ),
  // Tailwind's slate greys with a sky-blue accent.
  AppThemeDef(
    id: 'slate',
    name: 'Slate and sky',
    light: ThemeColours(
      primary: Color(0xFF0369A1), // sky-700
      onPrimary: Colors.white,
      bar: Color(0xFF0F172A), // slate-900
      onBar: Colors.white,
      surface: Color(0xFFF8FAFC), // slate-50
      onSurface: Color(0xFF0F172A), // slate-900
    ),
    dark: ThemeColours(
      primary: Color(0xFF38BDF8), // sky-400
      onPrimary: Color(0xFF0F172A),
      bar: Color(0xFF0F172A),
      onBar: Color(0xFFE0F2FE), // sky-100
      surface: Color(0xFF020617), // slate-950
      onSurface: Color(0xFFF1F5F9), // slate-100
    ),
  ),
  AppThemeDef(
    id: 'amber',
    name: 'Amber',
    light: ThemeColours(primary: Color(0xFFF5A623), onPrimary: Colors.black, bar: Color(0xFFF5A623), onBar: Colors.black),
    dark: ThemeColours(primary: Color(0xFFFAC775), onPrimary: Color(0xFF412402), bar: Color(0xFF633806), onBar: Color(0xFFFAEEDA)),
  ),
];

/// The theme with [id], or the default if there's no such theme.
AppThemeDef themeById(String id) => appThemes.firstWhere((t) => t.id == id, orElse: () => appThemes.first);

/// A full Material theme from [def] for light or dark mode.
ThemeData buildTheme(AppThemeDef def, Brightness brightness) {
  final c = brightness == Brightness.light ? def.light : def.dark;
  var scheme = ColorScheme.fromSeed(seedColor: def.light.primary, brightness: brightness)
      .copyWith(primary: c.primary, onPrimary: c.onPrimary);
  if (c.surface != null) scheme = scheme.copyWith(surface: c.surface, onSurface: c.onSurface);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    appBarTheme: AppBarTheme(backgroundColor: c.bar, foregroundColor: c.onBar),
    // Flat cards with a light outline. Pages add the side margins (see
    // pagePadding), so cards only space themselves vertically.
    cardTheme: CardThemeData(
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 6),
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    // One field style everywhere: outlined and compact.
    inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder(), isDense: true),
    listTileTheme: const ListTileThemeData(horizontalTitleGap: 12, minLeadingWidth: 24),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
  );
}
