import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/core/secrets.dart';

void main() {
  const classic = 'ghp_0123456789abcdefghijABCDEFGHIJ012345';
  const fineGrained = 'github_pat_11ABCDEFG0123456789_abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ012';

  group('isGitHubToken', () {
    test('accepts GitHub token shapes', () {
      expect(isGitHubToken(classic), isTrue);
      expect(isGitHubToken(fineGrained), isTrue);
    });

    test('rejects anything else, including characters a shell would act on', () {
      for (final bad in [
        '',
        'ghp_short',
        'not a token',
        '$classic\n',
        ' $classic',
        'ghp_0123456789abcdefghij&calc&BCDEFGHIJ012345',
        'ghp_0123456789abcdefghij%PATH%BCDEFGHIJ0123',
        'ghp_0123456789abcdefghij"quote"CDEFGHIJ0123',
        'password123',
      ]) {
        expect(isGitHubToken(bad), isFalse, reason: bad);
      }
    });
  });

  group('redactSecrets', () {
    test('masks the given token, any token-shaped text, and passwords in URLs', () {
      expect(redactSecrets('fatal: auth failed for $classic', token: classic), 'fatal: auth failed for ***');
      expect(redactSecrets('remote: $fineGrained rejected'), 'remote: *** rejected');
      expect(redactSecrets('fatal: https://x-access-token:abc@github.com/a/b'), 'fatal: https://***@github.com/a/b');
      expect(redactSecrets('nothing secret here'), 'nothing secret here');
    });
  });

  group('publish URL', () {
    test('only https GitHub URLs without credentials are safe for a token', () {
      expect(isSafeGitHubRemote('https://github.com/lectrical/question-banks.git'), isTrue);
      expect(isSafeGitHubRemote('https://github.com/lectrical/question-banks'), isTrue);
      for (final bad in [
        'http://github.com/lectrical/question-banks.git',
        'https://user:$classic@github.com/lectrical/question-banks.git',
        'https://$classic@github.com/lectrical/question-banks.git',
        'https://github.com.evil.example/lectrical/question-banks.git',
        'https://evil.example/github.com/lectrical/question-banks.git',
        'https://github.com/lectrical/question-banks.git?x=1',
        'git@github.com:lectrical/question-banks.git',
        'ext::sh -c calc',
        'C:/repos/banks.git',
      ]) {
        expect(isSafeGitHubRemote(bad), isFalse, reason: bad);
      }
    });

    test('a URL with a password or token in it is refused outright', () {
      expect(publishUrlProblem('https://github.com/lectrical/question-banks.git'), isNull);
      expect(publishUrlProblem('https://$classic@github.com/a/b.git'), isNotNull);
      expect(publishUrlProblem('https://user:pass@github.com/a/b.git'), isNotNull);
      expect(publishUrlProblem('https://github.com/a/b.git?token=$classic'), isNotNull);
    });
  });

  group('repo and branch names', () {
    test('repo names are owner/name only', () {
      expect(isSafeRepoSlug('lectrical/question-banks'), isTrue);
      expect(isSafeRepoSlug('Some-Owner/repo.name_2'), isTrue);
      for (final bad in ['', 'lectrical', '../x', 'a/b/c', 'a b/c', 'a/..', 'a/b?x', 'https://github.com/a/b']) {
        expect(isSafeRepoSlug(bad), isFalse, reason: bad);
      }
    });

    test('branch names can never be read as a git option', () {
      expect(isSafeBranch('main'), isTrue);
      expect(isSafeBranch('release/2026.1'), isTrue);
      for (final bad in ['', '-x', '--upload-pack=calc', 'a..b', 'a b', 'a~1', 'a^', 'a:b', 'a\\b', 'main.lock', '/main', 'main/']) {
        expect(isSafeBranch(bad), isFalse, reason: bad);
      }
    });
  });
}
