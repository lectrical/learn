import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/core/app.dart';
import 'package:lectrical_learn/core/settings.dart';
import 'package:lectrical_learn/modules/registry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('MCQ module registered and available on this platform', () {
    expect(modules.map((m) => m.id), contains('mcq'));
    expect(availableModules().map((m) => m.id), contains('mcq'));
  });

  testWidgets('home shows a tile for each available module', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final settings = SettingsRepository(await SharedPreferences.getInstance(), MemorySecretStore());
    await tester.pumpWidget(ProviderScope(
      overrides: [settingsProvider.overrideWithValue(settings)],
      child: const LectricalApp(),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Multiple choice'), findsOneWidget);
  });

  testWidgets('theme follows the setting', (tester) async {
    SharedPreferences.setMockInitialValues({'themeMode': 'dark'});
    final settings = SettingsRepository(await SharedPreferences.getInstance(), MemorySecretStore());
    await tester.pumpWidget(ProviderScope(
      overrides: [settingsProvider.overrideWithValue(settings)],
      child: const LectricalApp(),
    ));
    await tester.pumpAndSettle();
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode, ThemeMode.dark);
    await settings.setThemeMode(ThemeMode.light);
    await tester.pumpAndSettle();
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode, ThemeMode.light);
  });
}
