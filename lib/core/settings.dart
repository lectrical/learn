import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import 'secrets.dart';

/// Where secrets (access tokens) are kept. Never shared_preferences.
abstract class SecretStore {
  Future<String?> read(String key);
  Future<void> write(String key, String? value);
}

/// Secrets in the platform's secure storage (Credential Manager on Windows,
/// Keystore on Android, Keychain on iOS).
class SecureSecretStore implements SecretStore {
  SecureSecretStore([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage(iOptions: _iOS);

  /// On iPhone: readable only while the phone is unlocked, and never copied to
  /// another device or iCloud.
  static const _iOS = IOSOptions(accessibility: KeychainAccessibility.unlocked_this_device);

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String? value) =>
      value == null ? _storage.delete(key: key) : _storage.write(key: key, value: value);
}

/// Secrets held in memory, for tests.
class MemorySecretStore implements SecretStore {
  final _values = <String, String>{};

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String? value) async =>
      value == null ? _values.remove(key) : _values[key] = value;
}

/// Which access token: the phone's optional read token for a private banks
/// repo, or the Windows app's publishing token.
enum TokenKind { phoneRead, publish }

/// The app's settings. Plain values go in shared_preferences; tokens go in
/// the [SecretStore] only. Listeners are told about every change.
class SettingsRepository extends ChangeNotifier {
  SettingsRepository(this._prefs, this._secrets, {this.documentsPath});

  final SharedPreferences _prefs;
  final SecretStore _secrets;
  /// The user's Documents folder, for the default local banks path.
  final String? documentsPath;

  static const defaultVsCodePath = r'C:\Users\portal\Desktop\LFTP4WIN\system\applications\VSCode\bin\code.cmd';

  // Learner settings.
  String get banksRepo => _prefs.getString('banksRepo') ?? 'lectrical/question-banks';
  String get banksBranch => _prefs.getString('banksBranch') ?? 'main';
  ThemeMode get themeMode => switch (_prefs.getString('themeMode')) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
  /// The id of the chosen theme (see themes.dart). Before there were themes,
  /// `darkStyle` held `aura` or `aura-soft`, which are now theme ids.
  String get theme => _prefs.getString('theme') ?? _prefs.getString('darkStyle') ?? 'aura';
  Future<void> setTheme(String v) => _setString('theme', v);

  bool get haptics => _prefs.getBool('haptics') ?? true;
  Set<String> get hiddenBankIds => (_prefs.getStringList('hiddenBankIds') ?? const []).toSet();
  DateTime? get lastUpdateCheck {
    final s = _prefs.getString('lastUpdateCheck');
    return s == null ? null : DateTime.parse(s);
  }

  String? get installedSha => _prefs.getString('installedSha');

  /// When an open session was last on screen. At launch, time after this is
  /// not counted against the session (the app was closed).
  DateTime? get lastSeenAt {
    final s = _prefs.getString('lastSeenAt');
    return s == null ? null : DateTime.parse(s);
  }

  /// Written every second while a session runs, so listeners are not told.
  Future<void> setLastSeenAt(DateTime v) => _prefs.setString('lastSeenAt', v.toUtc().toIso8601String());

  /// How many questions to practise at most. Null means all (saved as 0).
  int? get practiceCount {
    final n = _prefs.getInt('practiceCount') ?? 20;
    return n == 0 ? null : n;
  }

  bool get practiceRandom => _prefs.getBool('practiceRandom') ?? true;

  /// Minutes, or null for no timer (saved as 0).
  int? get practiceTimer {
    final n = _prefs.getInt('practiceTimer') ?? 0;
    return n == 0 ? null : n;
  }

  Future<void> setPracticeCount(int? v) => _setInt('practiceCount', v ?? 0);
  Future<void> setPracticeTimer(int? v) => _setInt('practiceTimer', v ?? 0);
  Future<void> setPracticeRandom(bool v) async {
    await _prefs.setBool('practiceRandom', v);
    notifyListeners();
  }

  /// Whether practice asks where to look before the answers: `off`,
  /// `chapter` or `chapterAndSection`. Off at first.
  String get placeDrill => _prefs.getString('placeDrill') ?? 'off';
  Future<void> setPlaceDrill(String v) async {
    await _prefs.setString('placeDrill', v);
    notifyListeners();
  }

  /// Whether answers are shuffled in new practice sessions and mock tests.
  /// Off at first: answers stay in the order the bank gives them.
  bool get shuffleAnswers => _prefs.getBool('shuffleAnswers') ?? false;
  Future<void> setShuffleAnswers(bool v) async {
    await _prefs.setBool('shuffleAnswers', v);
    notifyListeners();
  }

  // Windows publishing settings.
  String get publishRepoUrl => _prefs.getString('publishRepoUrl') ?? 'https://github.com/lectrical/question-banks.git';
  String get publishBranch => _prefs.getString('publishBranch') ?? 'main';
  String get localBanksPath =>
      _prefs.getString('localBanksPath') ?? p.join(documentsPath ?? '', 'Lectrical', 'question-banks');
  String get authorName => _prefs.getString('authorName') ?? 'lectrical';
  String get authorEmail => _prefs.getString('authorEmail') ?? '14344693+lectrical@users.noreply.github.com';
  String get vsCodePath => _prefs.getString('vsCodePath') ?? defaultVsCodePath;

  /// The checked regulations (`<book>.regs`) the Author area shows beside a question. Local only.
  String get regsPath => _prefs.getString('regsPath') ?? '';

  Future<void> setBanksRepo(String v) => _setString('banksRepo', v);
  Future<void> setBanksBranch(String v) => _setString('banksBranch', v);
  Future<void> setThemeMode(ThemeMode v) => _setString('themeMode', v.name);
  Future<void> setHaptics(bool v) async {
    await _prefs.setBool('haptics', v);
    notifyListeners();
  }

  Future<void> setHiddenBankIds(Set<String> v) async {
    await _prefs.setStringList('hiddenBankIds', v.toList()..sort());
    notifyListeners();
  }

  Future<void> setLastUpdateCheck(DateTime v) => _setString('lastUpdateCheck', v.toUtc().toIso8601String());
  Future<void> setInstalledSha(String v) => _setString('installedSha', v);
  Future<void> setPublishRepoUrl(String v) => _setString('publishRepoUrl', v);
  Future<void> setPublishBranch(String v) => _setString('publishBranch', v);
  Future<void> setLocalBanksPath(String v) => _setString('localBanksPath', v);
  Future<void> setAuthorName(String v) => _setString('authorName', v);
  Future<void> setAuthorEmail(String v) => _setString('authorEmail', v);
  Future<void> setVsCodePath(String v) => _setString('vsCodePath', v);
  Future<void> setRegsPath(String v) => _setString('regsPath', v);

  Future<String?> readToken(TokenKind kind) => _secrets.read('token.${kind.name}');

  /// Saves (or, with null or empty, removes) a token. Only something shaped
  /// like a GitHub token is accepted; anything else throws [ArgumentError]
  /// and nothing is saved.
  Future<void> writeToken(TokenKind kind, String? value) async {
    if (value != null && value.isNotEmpty && !isGitHubToken(value)) {
      throw ArgumentError("That doesn't look like a GitHub access token");
    }
    await _secrets.write('token.${kind.name}', value == null || value.isEmpty ? null : value);
    notifyListeners();
  }

  Future<void> _setInt(String key, int value) async {
    await _prefs.setInt(key, value);
    notifyListeners();
  }

  Future<void> _setString(String key, String value) async {
    await _prefs.setString(key, value);
    notifyListeners();
  }
}

/// The app's settings. Overridden in `main()` once storage is open.
final settingsProvider = Provider<SettingsRepository>(
  (ref) => throw UnimplementedError('settingsProvider must be overridden in main()'),
);
