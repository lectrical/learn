import 'dart:math';

import 'package:bank_format/bank_format.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/core/clock.dart';
import 'package:lectrical_learn/core/error_log.dart';
import 'package:lectrical_learn/core/links.dart';
import 'package:lectrical_learn/core/router.dart';
import 'package:lectrical_learn/core/settings.dart';
import 'package:lectrical_learn/core/app_theme.dart';
import 'package:lectrical_learn/core/themes.dart';
import 'package:lectrical_learn/modules/mcq/data/bank_store.dart';
import 'package:lectrical_learn/modules/mcq/data/progress_db.dart';
import 'package:lectrical_learn/modules/mcq/data/session_repository.dart';
import 'package:lectrical_learn/modules/mcq/learn/mcq_providers.dart';
import 'package:lectrical_learn/modules/registry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixture_bank.dart';

/// A test clock that only moves when told to.
class TestClock {
  DateTime now = DateTime.utc(2026, 11, 29, 9);
  void advance(Duration d) => now = now.add(d);
}

/// Everything a learner-screen test needs: an in-memory database, settings,
/// the fixture bank(s) and a controllable clock.
class Harness {
  Harness._(this.db, this.settings, this.clock, this.banks);

  final ProgressDb db;
  final SettingsRepository settings;
  final TestClock clock;
  List<Bank> banks;

  late final SessionRepository sessions = SessionRepository(db, () => clock.now, Random(1));

  /// Links the app asked to open, in order (nothing is really opened).
  final opened = <Uri>[];

  /// The error log, in memory only.
  late final ErrorLog errorLog = ErrorLog(now: () => clock.now, device: 'test phone');

  static Future<Harness> create({List<Bank>? banks}) async {
    SharedPreferences.setMockInitialValues({'haptics': false});
    final settings = SettingsRepository(await SharedPreferences.getInstance(), MemorySecretStore());
    final db = ProgressDb(NativeDatabase.memory());
    addTearDown(db.close);
    return Harness._(db, settings, TestClock(), banks ?? [await fixtureBank()]);
  }

  /// The app's router at [location], with test overrides.
  Widget app(String location) => ProviderScope(
        overrides: [
          settingsProvider.overrideWithValue(settings),
          progressDbProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(() => clock.now),
          sessionRepositoryProvider.overrideWithValue(sessions),
          banksProvider.overrideWith((ref) async => banks),
          imageRootProvider.overrideWith((ref) async => fixtureRepoPath),
          errorLogProvider.overrideWithValue(errorLog),
          linkOpenerProvider.overrideWithValue((uri) async {
            opened.add(uri);
            return true;
          }),
        ],
        child: themedRouterApp(settings, location),
      );
}

/// The app's router at [location] with the app's themes, following the
/// appearance and theme in [settings] (as `LectricalApp` does).
Widget themedRouterApp(SettingsRepository settings, String location) {
  final router = buildRouter(availableModules(), initialLocation: location);
  return ListenableBuilder(
    listenable: settings,
    builder: (context, _) => MaterialApp.router(
      theme: materialTheme(themeFor(settings.theme).light, desktop: isDesktopPlatform),
      darkTheme: materialTheme(themeFor(settings.theme).dark, desktop: isDesktopPlatform),
      themeMode: settings.themeMode,
      routerConfig: router,
      builder: (context, child) => AppTheme(child: child!),
    ),
  );
}

/// Pumps until async database work has settled (drift needs real async).
Future<void> settle(WidgetTester tester, {int rounds = 15}) async {
  for (var i = 0; i < rounds; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 20));
  }
}

/// A phone-sized screen (360 × 780 logical pixels).
void usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

/// Scrolls [finder] into view, then taps it.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 8 && finder.evaluate().isEmpty; i++) {
    await tester.drag(find.byType(ListView).first, const Offset(0, -250));
    await tester.pump();
  }
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
}

/// Unmounts the app so live database streams are cancelled before the
/// in-memory database is closed.
Future<void> unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await settle(tester);
}

/// A non-breaking space, as used between numbers and units ("0.4 s").
final nbsp = String.fromCharCode(0xA0);
