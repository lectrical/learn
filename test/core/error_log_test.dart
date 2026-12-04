import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/core/error_log.dart';
import 'package:path/path.dart' as p;

/// A clock the test moves by hand.
class Clock {
  DateTime now = DateTime.utc(2026, 12, 4, 9);
  void advance(Duration d) => now = now.add(d);
}

/// A folder that's deleted after the test.
Directory tempFolder() {
  final dir = Directory.systemTemp.createTempSync('error_log_test');
  addTearDown(() => dir.deleteSync(recursive: true));
  return dir;
}

StackTrace stackOf(String text) => StackTrace.fromString(text);

void main() {
  late Clock clock;
  setUp(() => clock = Clock());

  ErrorLog memoryLog() => ErrorLog(now: () => clock.now, device: 'android 15');

  test('records the message, screen and device', () {
    final log = memoryLog();
    log.record(StateError('boom'), StackTrace.current, screen: '/mcq');
    expect(log.entries, hasLength(1));
    final e = log.entries.single;
    expect(e.message, contains('boom'));
    expect(e.screen, '/mcq');
    expect(e.device, 'android 15');
    expect(e.count, 1);
    expect(e.time, clock.now);
  });

  test('removes a token from the message and the stack', () {
    final log = memoryLog();
    final token = 'ghp_${'a' * 36}';
    log.record('failed with $token', stackOf('#0 fetch (https://user:secret@github.com/x)\n#1 main'));
    final e = log.entries.single;
    expect(e.message, isNot(contains(token)));
    expect(e.stack, isNot(contains('secret')));
    expect(e.message, contains('***'));
    expect(e.stack, contains('***'));
  });

  test('keeps the newest 50', () {
    final log = memoryLog();
    for (var i = 1; i <= 60; i++) {
      log.record('error $i', null);
    }
    expect(log.entries, hasLength(50));
    expect(log.entries.first.message, 'error 60');
    expect(log.entries.last.message, 'error 11');
  });

  test('the same error within a minute adds to its count', () {
    final log = memoryLog();
    final stack = stackOf('#0 build (a.dart:1)\n#1 main');
    log.record('again', stack);
    clock.advance(const Duration(seconds: 30));
    log.record('again', stack);
    expect(log.entries, hasLength(1));
    expect(log.entries.single.count, 2);
    expect(log.entries.single.time, clock.now);

    clock.advance(const Duration(minutes: 2));
    log.record('again', stack);
    expect(log.entries, hasLength(2));
    expect(log.entries.first.count, 1);
  });

  test('a different error in between still groups repeats', () {
    final log = memoryLog();
    log.record('a', null);
    log.record('b', null);
    log.record('a', null);
    expect(log.entries.map((e) => (e.message, e.count)), [('a', 2), ('b', 1)]);
  });

  test('cuts long stack traces', () {
    final log = memoryLog();
    log.record('deep', stackOf([for (var i = 0; i < 500; i++) '#$i frame$i'].join('\n')));
    expect(log.entries.single.stack.split('\n').length, lessThanOrEqualTo(40));
  });

  test('cuts long messages', () {
    final log = memoryLog();
    log.record('x' * 10000, null);
    expect(log.entries.single.message.length, lessThanOrEqualTo(2000));
  });

  test('saves and loads', () async {
    final file = File(p.join(tempFolder().path, 'error_log.json'));
    final log = ErrorLog(file: () async => file, now: () => clock.now, device: 'windows');
    await log.load();
    log.record('first', stackOf('#0 a'), screen: '/');
    clock.advance(const Duration(minutes: 5));
    log.record('second', stackOf('#0 b'), screen: '/mcq');
    await log.saved();

    final again = ErrorLog(file: () async => file, now: () => clock.now);
    await again.load();
    expect(again.entries.map((e) => e.message), ['second', 'first']);
    expect(again.entries.first.screen, '/mcq');
    expect(again.entries.first.device, 'windows');
    expect(again.entries.first.stack, contains('#0 b'));
  });

  test('a damaged file starts an empty log', () async {
    final file = File(p.join(tempFolder().path, 'error_log.json'))..writeAsStringSync('not json');
    final log = ErrorLog(file: () async => file, now: () => clock.now);
    await log.load();
    expect(log.entries, isEmpty);
  });

  test('a file in the wrong shape starts an empty log', () async {
    final file = File(p.join(tempFolder().path, 'error_log.json'))
      ..writeAsStringSync(jsonEncode({'entries': 'oops', 'seenAt': 3}));
    final log = ErrorLog(file: () async => file, now: () => clock.now);
    await log.load();
    expect(log.entries, isEmpty);
  });

  test('a failed save is dropped quietly', () async {
    final file = File(p.join(tempFolder().path, 'no such folder', 'error_log.json'));
    final log = ErrorLog(file: () async => file, now: () => clock.now);
    log.record('still kept', null);
    await log.saved();
    expect(log.entries.single.message, 'still kept');
  });

  test('a file that cannot be found is dropped quietly', () async {
    final log = ErrorLog(file: () async => throw const FileSystemException('no support folder'), now: () => clock.now);
    log.record('still kept', null);
    await log.saved();
    await log.load();
    expect(log.entries.single.message, 'still kept');
  });

  test('an error before the file is ready is saved later', () async {
    final file = File(p.join(tempFolder().path, 'error_log.json'));
    final ready = Completer<File>();
    final log = ErrorLog(file: () => ready.future, now: () => clock.now);
    log.record('early', null);
    final loading = log.load();
    ready.complete(file);
    await loading;
    await log.saved();
    expect(file.readAsStringSync(), contains('early'));
  });

  test('an error during start-up keeps the saved log', () async {
    final file = File(p.join(tempFolder().path, 'error_log.json'));
    final before = ErrorLog(file: () async => file, now: () => clock.now);
    await before.load();
    before.record('from last time', null);
    await before.saved();

    clock.advance(const Duration(hours: 1));
    final log = ErrorLog(file: () async => file, now: () => clock.now);
    log.record('while starting', null);
    await log.load();
    await log.saved();
    expect(log.entries.map((e) => e.message), ['while starting', 'from last time']);

    final again = ErrorLog(file: () async => file, now: () => clock.now);
    await again.load();
    expect(again.entries.map((e) => e.message), ['while starting', 'from last time']);
  });

  test('a flood of errors does not pile up saves', () async {
    final file = File(p.join(tempFolder().path, 'error_log.json'));
    var asked = 0;
    final log = ErrorLog(
      file: () async {
        asked++;
        return file;
      },
      now: () => clock.now,
    );
    await log.load();
    for (var i = 0; i < 1000; i++) {
      log.record('flood', null);
    }
    await log.saved();
    expect(asked, lessThanOrEqualTo(3)); // one read, at most two saves
    expect(log.entries.single.count, 1000);
    expect(file.readAsStringSync(), contains('1000'));
  });

  test('a long flood saves now and then, not all the time', () async {
    final file = File(p.join(tempFolder().path, 'error_log.json'));
    var asked = 0;
    final log = ErrorLog(
      file: () async {
        asked++;
        return file;
      },
      now: () => clock.now,
      saveGap: const Duration(milliseconds: 200),
    );
    await log.load();
    final timer = Stopwatch()..start();
    for (var i = 0; i < 50; i++) {
      log.record('flood', null);
      await Future<void>.delayed(const Duration(milliseconds: 4));
    }
    await log.saved();
    // One read, then a save at most every 200 ms (plus the first and the last).
    expect(asked, lessThanOrEqualTo(3 + timer.elapsedMilliseconds ~/ 200));
    expect(file.readAsStringSync(), contains('"count":50'));
  });

  test('a save goes through a temporary file, so a cut-off save leaves the last one whole', () async {
    final file = File(p.join(tempFolder().path, 'error_log.json'));
    final log = ErrorLog(file: () async => file, now: () => clock.now);
    await log.load();
    log.record('kept', null);
    await log.saved();
    // Block the temporary file, as if the next save were cut off part-way.
    Directory('${file.path}.tmp').createSync();
    clock.advance(const Duration(minutes: 5));
    log.record('not saved', null);
    await log.saved();
    final saved = file.readAsStringSync();
    expect(saved, contains('kept'));
    expect(saved, isNot(contains('not saved')));
    expect(() => jsonDecode(saved), returnsNormally);
  });

  test('new count until seen', () async {
    final file = File(p.join(tempFolder().path, 'error_log.json'));
    final log = ErrorLog(file: () async => file, now: () => clock.now);
    await log.load();
    log.record('one', null);
    log.record('two', null);
    expect(log.newCount, 2);
    clock.advance(const Duration(minutes: 1));
    await log.markSeen();
    expect(log.newCount, 0);
    clock.advance(const Duration(minutes: 1));
    log.record('three', null);
    expect(log.newCount, 1);
    await log.saved();

    final again = ErrorLog(file: () async => file, now: () => clock.now);
    await again.load();
    expect(again.newCount, 1);
  });

  test('clear empties the log and the file', () async {
    final file = File(p.join(tempFolder().path, 'error_log.json'));
    final log = ErrorLog(file: () async => file, now: () => clock.now);
    await log.load();
    log.record('gone soon', null);
    await log.saved();
    expect(file.readAsStringSync(), contains('gone soon'));
    await log.clear();
    expect(log.entries, isEmpty);
    expect(log.newCount, 0);
    expect(file.readAsStringSync(), isNot(contains('gone soon')));
  });

  test('asText lists every entry with its details', () {
    final log = memoryLog();
    log.record('alpha', stackOf('#0 here'), screen: '/mcq');
    log.record('alpha', stackOf('#0 here'), screen: '/mcq');
    log.record('beta', null, screen: '/');
    final text = log.asText();
    for (final s in ['alpha', 'beta', '/mcq', '2 times', '#0 here', 'android 15', '2026-12-04']) {
      expect(text, contains(s));
    }
  });

  test('listeners hear about new errors', () async {
    final log = memoryLog();
    var heard = 0;
    log.addListener(() => heard++);
    log.record('news', null);
    await Future<void>.delayed(Duration.zero);
    expect(heard, greaterThan(0));
  });
}
