import 'dart:io';
import 'dart:ui' show AppExitResponse;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/app.dart';
import 'core/error_log.dart';
import 'core/settings.dart';
import 'modules/mcq/data/bank_store.dart';
import 'modules/mcq/data/bank_updater.dart';
import 'modules/mcq/data/session_repository.dart';
import 'modules/mcq/mcq_module.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Catch errors first, so nothing that goes wrong while starting is lost.
  final errorLog = ErrorLog(
    file: () async => File(p.join((await getApplicationSupportDirectory()).path, 'error_log.json')),
    device: '${Platform.operatingSystem} ${Platform.operatingSystemVersion}',
  );
  catchErrors(errorLog);
  await errorLog.load();

  final prefs = await SharedPreferences.getInstance();
  final documents = await getApplicationDocumentsDirectory();
  final settings = SettingsRepository(prefs, SecureSecretStore(), documentsPath: documents.path);

  final bankStore = BankStore(
    root: getApplicationSupportDirectory,
    starterZip: () async => (await rootBundle.load('assets/starter_banks.zip')).buffer.asUint8List(),
    authorRepoPath: McqModule.authorAvailable ? settings.localBanksPath : null,
  );

  final container = ProviderContainer(
    overrides: [
      settingsProvider.overrideWithValue(settings),
      bankStoreProvider.overrideWithValue(bankStore),
      errorLogProvider.overrideWithValue(errorLog),
    ],
  );

  // A test's timer never runs while the app is closed or in the background:
  // anything left running is paused now, and again whenever the app is
  // hidden. (An expired mock test is finished instead.)
  final sessions = container.read(sessionRepositoryProvider);
  await sessions.pauseAllActive(lastSeen: settings.lastSeenAt);
  AppLifecycleListener(
    onHide: sessions.pauseAllActive,
    onPause: sessions.pauseAllActive,
    onDetach: sessions.pauseAllActive,
    // Closing the window on Windows: finish the pause before exiting.
    onExitRequested: () async {
      await sessions.pauseAllActive();
      return AppExitResponse.exit;
    },
  );

  runApp(UncontrolledProviderScope(container: container, child: const LectricalApp()));

  // Once a day, check GitHub for updated banks after the first frame. Quiet
  // unless something changed. (On Windows the author's local repo is used
  // instead, so this has no visible effect there.)
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    final result = await container.read(bankUpdaterProvider).autoUpdateIfDue();
    if (result?.status == UpdateStatus.updated) {
      container.invalidate(bankLoadProvider);
      showAppToast(result!.messages.join('\n'));
    }
  });
}
