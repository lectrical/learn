import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/core/error_log.dart';

void main() {
  late ErrorLog log;
  late int previousCalls;

  setUp(() {
    // Put Flutter's handlers back afterwards, whatever the test did.
    final flutterBefore = FlutterError.onError;
    final platformBefore = PlatformDispatcher.instance.onError;
    addTearDown(() {
      FlutterError.onError = flutterBefore;
      PlatformDispatcher.instance.onError = platformBefore;
      currentScreen = '';
    });
    previousCalls = 0;
    FlutterError.onError = (_) => previousCalls++;
    log = ErrorLog(now: () => DateTime.utc(2026, 12, 4, 9));
    catchErrors(log);
  });

  test('an error inside Flutter is recorded', () {
    FlutterError.onError!(FlutterErrorDetails(exception: StateError('in build'), stack: StackTrace.current));
    expect(log.entries.single.message, contains('in build'));
    expect(previousCalls, 1, reason: "Flutter's own handling still runs");
  });

  test('an error outside Flutter is recorded', () {
    final handled = PlatformDispatcher.instance.onError!(StateError('async'), StackTrace.current);
    expect(log.entries.single.message, contains('async'));
    expect(handled, isFalse, reason: 'the engine still reports it as before');
  });

  test('the screen comes from currentScreen', () {
    currentScreen = '/mcq/progress';
    FlutterError.onError!(FlutterErrorDetails(exception: StateError('here')));
    expect(log.entries.single.screen, '/mcq/progress');
  });
}
