import 'dart:io';

import 'package:bank_format/bank_format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/core/settings.dart';
import 'package:lectrical_learn/modules/mcq/author/git_publisher.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/fixture_bank.dart';

/// Shaped like a real GitHub token (the app refuses anything else).
const testToken = 'ghp_0123456789abcdefghijABCDEFGHIJ012345';

late Directory root;
late String remote;
late String app;
late String other;

Future<void> git(List<String> args, String dir) async {
  final r = await Process.run('git', args, workingDirectory: dir);
  if (r.exitCode != 0) throw StateError('git ${args.join(' ')}: ${r.stderr}');
}

Future<String> gitOut(List<String> args, String dir) async =>
    ((await Process.run('git', args, workingDirectory: dir)).stdout as String).trim();

Future<String> clone(String name) async {
  await git(['clone', '-q', remote, name], root.path);
  final dir = p.join(root.path, name);
  await git(['config', 'user.name', 'Someone Else'], dir);
  await git(['config', 'user.email', 'else@example.com'], dir);
  return dir;
}

File sectionFile(String repo) => File(p.join(repo, 'banks', 'bs7671', 'sections', 'part-6-inspection-testing.yaml'));
File bankFile(String repo) => File(p.join(repo, 'banks', 'bs7671', 'bank.yaml'));

/// Records every git call and whether it carried a token.
class SpyGit extends GitRunner {
  final calls = <(List<String>, String?)>[];

  @override
  Future<GitResult> run(List<String> args, {required String workingDir, String? token}) {
    calls.add((args, token));
    return super.run(args, workingDir: workingDir, token: token);
  }
}

Future<GitPublisher> publisher({String? token, GitRunner? runner, String? url, String branch = 'main'}) async {
  SharedPreferences.setMockInitialValues({
    'publishRepoUrl': url ?? remote,
    'publishBranch': branch,
    'localBanksPath': app,
    'authorName': 'lectrical',
    'authorEmail': '14344693+lectrical@users.noreply.github.com',
  });
  final settings = SettingsRepository(await SharedPreferences.getInstance(), MemorySecretStore());
  if (token != null) await settings.writeToken(TokenKind.publish, token);
  return GitPublisher(runner ?? GitRunner(), settings, () => loadBanksRepo(DirectorySource(app)));
}

void main() {
  setUp(() async {
    root = Directory.systemTemp.createTempSync('git_publisher_test_');
    remote = p.join(root.path, 'remote.git');
    await git(['init', '-q', '--bare', '-b', 'main', remote], root.path);
    final seed = await clone('seed');
    await git(['checkout', '-q', '-b', 'main'], seed);
    for (final f in Directory(fixtureRepoPath).listSync(recursive: true).whereType<File>()) {
      final target = File(p.join(seed, p.relative(f.path, from: fixtureRepoPath)));
      target.parent.createSync(recursive: true);
      f.copySync(target.path);
    }
    await git(['add', '-A'], seed);
    await git(['commit', '-q', '-m', 'seed'], seed);
    await git(['push', '-q', '-u', 'origin', 'main'], seed);
    app = await clone('app');
    other = await clone('other');
  });
  tearDown(() => root.deleteSync(recursive: true));

  test('publish commits with configured author and pushes', () async {
    final pub = await publisher();
    sectionFile(app).writeAsStringSync(sectionFile(app).readAsStringSync().replaceFirst('Which test comes first', 'Which test is done first'));
    final changes = await pub.changes();
    expect(changes.single.bankFolder, 'banks/bs7671');
    expect(await pub.defaultMessage(), 'Update BS 7671 Wiring Regulations');
    final out = await pub.publish('Update BS 7671 Wiring Regulations');
    expect(out.status, PublishStatus.published, reason: out.message);
    final log = await gitOut(['log', '-1', '--format=%an <%ae>|%s', 'main'], remote);
    expect(log, 'lectrical <14344693+lectrical@users.noreply.github.com>|Update BS 7671 Wiring Regulations');
  });

  test('publish blocked by validation errors', () async {
    final pub = await publisher();
    sectionFile(app).writeAsStringSync('section: part-6\nquestions:\n  - id: q-cc33dd44\n    question: Q?\n    answers: [a, b]\n');
    final before = await gitOut(['rev-parse', 'main'], remote);
    final out = await pub.publish('Broken');
    expect(out.status, PublishStatus.blockedByErrors);
    expect(await gitOut(['rev-parse', 'main'], remote), before);
  });

  test('nothing to publish', () async {
    final out = await (await publisher()).publish('Nothing');
    expect(out.status, PublishStatus.nothingToPublish);
    expect(out.message, 'Nothing to publish');
  });

  test('publish rebases onto remote change', () async {
    // Someone else (an AI assistant, say) changes bank.yaml and pushes.
    bankFile(other).writeAsStringSync(bankFile(other).readAsStringSync().replaceFirst('licence: CC-BY-4.0', 'licence: CC-BY-SA-4.0'));
    await git(['commit', '-q', '-am', 'licence'], other);
    await git(['push', '-q'], other);
    // Meanwhile the app changes a section file.
    sectionFile(app).writeAsStringSync(sectionFile(app).readAsStringSync().replaceFirst('Polarity', 'Polarity check'));
    final out = await (await publisher()).publish('Edit part 6');
    expect(out.status, PublishStatus.published, reason: out.message);
    final subjects = await gitOut(['log', '--format=%s', 'main'], remote);
    expect(subjects.split('\n').take(2), ['Edit part 6', 'licence']);
  });

  test('conflict leaves remote untouched', () async {
    sectionFile(other).writeAsStringSync(sectionFile(other).readAsStringSync().replaceFirst('Polarity', 'Polarity (other)'));
    await git(['commit', '-q', '-am', 'other edit'], other);
    await git(['push', '-q'], other);
    final remoteHead = await gitOut(['rev-parse', 'main'], remote);
    sectionFile(app).writeAsStringSync(sectionFile(app).readAsStringSync().replaceFirst('Polarity', 'Polarity (app)'));
    final out = await (await publisher()).publish('App edit');
    expect(out.status, PublishStatus.conflict);
    expect(out.message, 'The online copy changed in a way that clashes with yours. Open the folder in VS Code to fix it.');
    expect(await gitOut(['rev-parse', 'main'], remote), remoteHead);
    expect(await gitOut(['status', '--porcelain'], app), isEmpty);
  });

  test('token never written to git config', () async {
    final pub = await publisher(token: 'ghp_0123456789abcdefghijABCDEFGHIJ012345');
    sectionFile(app).writeAsStringSync(sectionFile(app).readAsStringSync().replaceFirst('Polarity', 'Polarity!'));
    final out = await pub.publish('With token');
    expect(out.status, PublishStatus.published, reason: out.message);
    expect(File(p.join(app, '.git', 'config')).readAsStringSync(), isNot(contains('ghp_0123456789abcdefghijABCDEFGHIJ012345')));
    expect(out.message, isNot(contains('ghp_0123456789abcdefghijABCDEFGHIJ012345')));
    final r = await GitRunner().run(['remote', '-v'], workingDir: app, token: 'ghp_0123456789abcdefghijABCDEFGHIJ012345');
    expect('${r.stdout}${r.stderr}', isNot(contains('ghp_0123456789abcdefghijABCDEFGHIJ012345')));
  });

  test('git output never shows a token or a password in a URL', () {
    expect(GitRunner.redact('fatal: https://x-access-token:$testToken@github.com', testToken), 'fatal: https://***@github.com');
    expect(GitRunner.redact('remote: $testToken', null), 'remote: ***');
    expect(GitRunner.redact('nothing here', null), 'nothing here');
  });

  test('the token is only handed to git for an https GitHub address', () async {
    final spy = SpyGit();
    final pub = await publisher(token: testToken, runner: spy);
    sectionFile(app).writeAsStringSync(sectionFile(app).readAsStringSync().replaceFirst('Polarity', 'Polarity!'));
    final out = await pub.publish('Local remote');
    expect(out.status, PublishStatus.published, reason: out.message);
    expect(spy.calls, isNotEmpty);
    expect([for (final (_, t) in spy.calls) t], everyElement(isNull), reason: 'the remote here is a folder, not GitHub');
  });

  test('a publishing address with a token in it is refused before git runs', () async {
    final spy = SpyGit();
    final pub = await publisher(token: testToken, runner: spy, url: 'https://$testToken@github.com/lectrical/question-banks.git');
    Directory(app).deleteSync(recursive: true);
    final out = await pub.clone();
    expect(out.status, PublishStatus.failed);
    expect(out.message, isNot(contains(testToken)));
    expect(spy.calls, isEmpty);
    expect(await pub.testConnection(), isNot(contains(testToken)));
    expect(spy.calls, isEmpty);
  });

  test('a branch git could read as an option is refused before git runs', () async {
    final spy = SpyGit();
    final pub = await publisher(runner: spy, branch: '--upload-pack=calc');
    sectionFile(app).writeAsStringSync(sectionFile(app).readAsStringSync().replaceFirst('Polarity', 'Polarity!'));
    final out = await pub.publish('Bad branch');
    expect(out.status, PublishStatus.failed);
    expect([for (final (args, _) in spy.calls) ...args], isNot(contains(contains('upload-pack'))));
  });

  test('the token is withheld if any fetch or push address of origin is not GitHub', () async {
    final pub = await publisher(token: testToken);
    await git(['remote', 'set-url', 'origin', 'https://github.com/lectrical/question-banks.git'], app);
    expect(await pub.tokenForOrigin(), testToken);
    await git(['config', 'remote.origin.pushurl', 'https://evil.example/steal.git'], app);
    expect(await pub.tokenForOrigin(), isNull, reason: 'a push address elsewhere');
    await git(['config', '--unset', 'remote.origin.pushurl'], app);
    await git(['config', '--add', 'remote.origin.url', 'https://evil.example/second.git'], app);
    expect(await pub.tokenForOrigin(), isNull, reason: 'a second fetch address elsewhere');
  });

  test('git gets no hooks and https only while it holds a token', () {
    final withToken = GitRunner.gitArgs(['push'], hooksDir: 'H');
    expect(withToken, containsAllInOrder(['-c', 'credential.helper=']));
    expect(withToken, containsAllInOrder(['-c', 'core.hooksPath=H']));
    expect(withToken, containsAllInOrder(['-c', 'protocol.allow=never', '-c', 'protocol.https.allow=always']));
    expect(withToken.last, 'push');
    expect(GitRunner.gitArgs(['status']), ['-c', 'credential.helper=', 'status']);
  });

  test('a token with characters a shell would act on is never handed to git', () async {
    final r = await GitRunner().run(['--version'], workingDir: root.path, token: 'ghp_0123456789abcdefghij&calc&BCDEFGHIJ012345');
    expect(r.ok, isFalse);
    expect(r.stderr, isNot(contains('calc')));
  });

  test('getLatest pulls remote changes', () async {
    bankFile(other).writeAsStringSync(bankFile(other).readAsStringSync().replaceFirst('licence: CC-BY-4.0', 'licence: MIT'));
    await git(['commit', '-q', '-am', 'licence'], other);
    await git(['push', '-q'], other);
    final out = await (await publisher()).getLatest();
    expect(out.status, PublishStatus.published, reason: out.message);
    expect(bankFile(app).readAsStringSync(), contains('licence: MIT'));
  });

  test('test connection reports read and push', () async {
    final report = await (await publisher()).testConnection();
    expect(report, 'Can read ✓   Can push ✓');
  });
}
