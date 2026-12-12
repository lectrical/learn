import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/core/settings.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<SettingsRepository> makeSettings() async {
  SharedPreferences.setMockInitialValues({});
  return SettingsRepository(
    await SharedPreferences.getInstance(),
    MemorySecretStore(),
    documentsPath: r'C:\Users\me\Documents',
  );
}

void main() {
  test('defaults', () async {
    final s = await makeSettings();
    expect(s.banksRepo, 'lectrical/question-banks');
    expect(s.banksBranch, 'main');
    expect(s.themeMode, ThemeMode.system);
    expect(s.haptics, isTrue);
    expect(s.hiddenBankIds, isEmpty);
    expect(s.lastUpdateCheck, isNull);
    expect(s.installedSha, isNull);
    expect(s.publishRepoUrl, 'https://github.com/lectrical/question-banks.git');
    expect(s.publishBranch, 'main');
    expect(s.localBanksPath, r'C:\Users\me\Documents\Lectrical\question-banks');
    expect(s.authorName, 'lectrical');
    expect(s.authorEmail, '14344693+lectrical@users.noreply.github.com');
    expect(s.vsCodePath, r'C:\Users\portal\Desktop\LFTP4WIN\system\applications\VSCode\bin\code.cmd');
  });

  test('setters persist and notify', () async {
    final s = await makeSettings();
    var notified = 0;
    s.addListener(() => notified++);
    await s.setThemeMode(ThemeMode.dark);
    await s.setHaptics(false);
    await s.setHiddenBankIds({'a', 'b'});
    await s.setLastUpdateCheck(DateTime.utc(2026, 11, 29, 12));
    await s.setInstalledSha('abc123');
    await s.setBanksRepo('someone/banks');
    expect(notified, 6);
    final again = SettingsRepository(await SharedPreferences.getInstance(), MemorySecretStore());
    expect(again.themeMode, ThemeMode.dark);
    expect(again.haptics, isFalse);
    expect(again.hiddenBankIds, {'a', 'b'});
    expect(again.lastUpdateCheck, DateTime.utc(2026, 11, 29, 12));
    expect(again.installedSha, 'abc123');
    expect(again.banksRepo, 'someone/banks');
  });

  test('where to look is off by default and remembered', () async {
    final s = await makeSettings();
    expect(s.placeDrill, 'off');
    await s.setPlaceDrill('chapterAndSection');
    expect(s.placeDrill, 'chapterAndSection');
  });

  test('practice options are remembered, and All and no timer can be chosen again', () async {
    final s = await makeSettings();
    expect((s.practiceCount, s.practiceRandom, s.practiceTimer), (20, true, null));
    await s.setPracticeCount(null);
    await s.setPracticeRandom(false);
    await s.setPracticeTimer(30);
    final again = SettingsRepository(await SharedPreferences.getInstance(), MemorySecretStore());
    expect((again.practiceCount, again.practiceRandom, again.practiceTimer), (null, false, 30));
    var notified = 0;
    again.addListener(() => notified++);
    await again.setPracticeCount(50);
    await again.setPracticeTimer(null);
    expect((again.practiceCount, again.practiceTimer), (50, null));
    expect(notified, 2);
  });

  test('answer order is fixed until shuffling is chosen, and is remembered', () async {
    final s = await makeSettings();
    expect(s.shuffleAnswers, isFalse);
    var notified = 0;
    s.addListener(() => notified++);
    await s.setShuffleAnswers(true);
    expect(notified, 1);
    final again = SettingsRepository(await SharedPreferences.getInstance(), MemorySecretStore());
    expect(again.shuffleAnswers, isTrue);
  });

  test('tokens live only in the secret store', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final secrets = MemorySecretStore();
    final s = SettingsRepository(prefs, secrets);
    await s.writeToken(TokenKind.publish, 'ghp_0123456789abcdefghijABCDEFGHIJ012345');
    expect(await s.readToken(TokenKind.publish), 'ghp_0123456789abcdefghijABCDEFGHIJ012345');
    expect(await s.readToken(TokenKind.phoneRead), isNull);
    for (final key in prefs.getKeys()) {
      expect(prefs.get(key).toString(), isNot(contains('ghp_0123456789abcdefghijABCDEFGHIJ012345')));
    }
    await s.writeToken(TokenKind.publish, null);
    expect(await s.readToken(TokenKind.publish), isNull);
  });
  test('only something shaped like a GitHub token can be saved', () async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsRepository(await SharedPreferences.getInstance(), MemorySecretStore());
    for (final bad in ['password123', 'ghp_short', 'ghp_0123456789abcdefghij&calc&BCDEFGHIJ012345', ' ghp_0123456789abcdefghijABCDEFGHIJ012345']) {
      expect(() => s.writeToken(TokenKind.publish, bad), throwsArgumentError, reason: bad);
    }
    expect(await s.readToken(TokenKind.publish), isNull);
  });
}
