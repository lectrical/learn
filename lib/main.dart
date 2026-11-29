import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/app.dart';
import 'core/settings.dart';
import 'modules/mcq/data/bank_store.dart';
import 'modules/mcq/mcq_module.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final documents = await getApplicationDocumentsDirectory();
  final settings = SettingsRepository(prefs, SecureSecretStore(), documentsPath: documents.path);

  final bankStore = BankStore(
    root: getApplicationSupportDirectory,
    starterZip: () async => (await rootBundle.load('assets/starter_banks.zip')).buffer.asUint8List(),
    authorRepoPath: McqModule.authorAvailable ? settings.localBanksPath : null,
  );

  runApp(ProviderScope(
    overrides: [
      settingsProvider.overrideWithValue(settings),
      bankStoreProvider.overrideWithValue(bankStore),
    ],
    child: const LectricalApp(),
  ));
}
