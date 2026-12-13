import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/core/app.dart';
import 'package:lectrical_learn/core/settings.dart';
import 'package:lectrical_learn/modules/mcq/mcq_module.dart';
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

  testWidgets('on Windows, home has an Author button that can be tapped', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final settings = SettingsRepository(await SharedPreferences.getInstance(), MemorySecretStore());
    await tester.pumpWidget(ProviderScope(
      overrides: [settingsProvider.overrideWithValue(settings)],
      child: const LectricalApp(),
    ));
    await tester.pumpAndSettle();
    if (!McqModule.authorAvailable) return expect(find.text('Author'), findsNothing);
    expect(find.text('Author').hitTestable(), findsOneWidget);
  });

  testWidgets('Back on Multiple choice returns to home, where Author is', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final settings = SettingsRepository(await SharedPreferences.getInstance(), MemorySecretStore());
    await tester.pumpWidget(ProviderScope(
      overrides: [settingsProvider.overrideWithValue(settings)],
      child: const LectricalApp(),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Multiple choice'));
    await tester.pumpAndSettle();
    expect(find.text('Practice and mock tests'), findsNothing, reason: 'Multiple choice is open');

    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Practice and mock tests'), findsOneWidget, reason: 'back on home');
    if (McqModule.authorAvailable) expect(find.text('Author').hitTestable(), findsOneWidget);
  });

  testWidgets('Back still goes home after Multiple choice is redrawn under another screen', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final settings = SettingsRepository(await SharedPreferences.getInstance(), MemorySecretStore());
    await tester.pumpWidget(ProviderScope(
      overrides: [settingsProvider.overrideWithValue(settings)],
      child: const LectricalApp(),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Multiple choice'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    // Redraws every screen, the covered Multiple choice one too.
    await settings.setThemeMode(ThemeMode.dark);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Progress'), findsOneWidget, reason: 'back on Multiple choice');

    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Practice and mock tests'), findsOneWidget, reason: 'back on home');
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
