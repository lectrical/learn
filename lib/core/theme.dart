import 'package:material_ui/material_ui.dart';

/// The app's default accent (amber, like a test lamp).
const Color appSeed = Color(0xFFF5A623);

ThemeData lightTheme(Color seed) => _theme(seed, Brightness.light);
ThemeData darkTheme(Color seed) => _theme(seed, Brightness.dark);

ThemeData _theme(Color seed, Brightness brightness) {
  final scheme = ColorScheme.fromSeed(seedColor: seed, brightness: brightness);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    cardTheme: const CardThemeData(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    ),
  );
}

/// Colours for right and wrong answers. Always shown with an icon and a
/// label too, so the meaning never depends on colour alone.
extension AnswerColours on ColorScheme {
  bool get _dark => brightness == Brightness.dark;

  Color get correct => _dark ? const Color(0xFF81C784) : const Color(0xFF2E7D32);
  Color get onCorrect => _dark ? const Color(0xFF0B2E0F) : Colors.white;
  Color get correctContainer =>
      _dark ? const Color(0xFF1B3D1F) : const Color(0xFFE3F4E4);

  Color get wrong => _dark ? const Color(0xFFE57373) : const Color(0xFFC62828);
  Color get onWrong => _dark ? const Color(0xFF3B0A0A) : Colors.white;
  Color get wrongContainer =>
      _dark ? const Color(0xFF4A1515) : const Color(0xFFFBE4E4);
}
