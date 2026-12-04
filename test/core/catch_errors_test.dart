import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lectrical_learn/core/error_log.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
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

  test('a listener that throws does not set off a loop', () async {
    log.addListener(() => throw StateError('listener'));
    log.record('first', null);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    final total = log.entries.fold<int>(0, (n, e) => n + e.count);
    expect(total, lessThanOrEqualTo(3));
  }, timeout: const Timeout(Duration(seconds: 10)));

  testWidgets('the screen follows pages that are pushed and popped', (tester) async {
    Widget page(BuildContext context, GoRouterState state) => const SizedBox();
    final router = GoRouter(
      initialLocation: '/mcq',
      routes: [
        GoRoute(path: '/mcq', builder: page),
        GoRoute(path: '/mcq/settings', builder: page),
      ],
    );
    addTearDown(router.dispose);
    addTearDown(trackScreen(router));
    await tester.pumpWidget(WidgetsApp.router(routerConfig: router, color: const Color(0xFF000000)));
    await tester.pumpAndSettle();
    expect(currentScreen, '/mcq');
    router.push('/mcq/settings');
    await tester.pumpAndSettle();
    expect(currentScreen, '/mcq/settings');
    router.pop();
    await tester.pumpAndSettle();
    expect(currentScreen, '/mcq');
  });
}
