import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/core/app.dart';
import 'package:lectrical_learn/core/settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('launch update message shows as a toast', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final settings = SettingsRepository(await SharedPreferences.getInstance(), MemorySecretStore());
    await tester.pumpWidget(ProviderScope(overrides: [settingsProvider.overrideWithValue(settings)], child: const LectricalApp()));
    await tester.pumpAndSettle();
    // Called from outside any widget, as main.dart does after the daily update.
    showAppToast('Banks updated');
    await tester.pumpAndSettle();
    expect(find.text('Banks updated'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
  });
}
