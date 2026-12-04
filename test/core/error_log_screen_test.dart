import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';

Future<Harness> openAt(WidgetTester tester, String location, {void Function(Harness h)? seed}) async {
  usePhoneScreen(tester);
  final h = (await tester.runAsync(Harness.create))!;
  seed?.call(h);
  await tester.pumpWidget(h.app(location));
  await settle(tester);
  return h;
}

void main() {
  testWidgets('empty log says so', (tester) async {
    await openAt(tester, '/error-log');
    expect(find.text('Error log'), findsOneWidget);
    expect(find.text('No errors recorded.'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('lists errors newest first, with repeats', (tester) async {
    await openAt(
      tester,
      '/error-log',
      seed: (h) {
        h.errorLog.record('first', StackTrace.fromString('#0 a'));
        h.clock.advance(const Duration(minutes: 5));
        h.errorLog.record('second', StackTrace.fromString('#0 b'));
        h.errorLog.record('second', StackTrace.fromString('#0 b'));
      },
    );
    expect(tester.getTopLeft(find.text('second')).dy, lessThan(tester.getTopLeft(find.text('first')).dy));
    expect(find.textContaining('2 times'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('tapping an error shows its details', (tester) async {
    await openAt(
      tester,
      '/error-log',
      seed: (h) => h.errorLog.record('boom', StackTrace.fromString('#0 explode (bomb.dart:7)'), screen: '/mcq'),
    );
    expect(find.textContaining('bomb.dart:7'), findsNothing);
    await tester.tap(find.text('boom'));
    await settle(tester);
    expect(find.textContaining('bomb.dart:7'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('Clear asks, then empties the log', (tester) async {
    final h = await openAt(tester, '/error-log', seed: (h) => h.errorLog.record('boom', null));
    await tester.tap(find.text('Clear'));
    await settle(tester);
    expect(find.text('Clear the error log?'), findsOneWidget);
    await tester.tap(find.text('Clear').last);
    await settle(tester);
    expect(find.text('No errors recorded.'), findsOneWidget);
    expect(h.errorLog.entries, isEmpty);
    await unmount(tester);
  });

  testWidgets('Settings shows how many are new, until the log is opened', (tester) async {
    await openAt(
      tester,
      '/mcq/settings',
      seed: (h) {
        h.errorLog.record('one', null);
        h.errorLog.record('two', null);
      },
    );
    await tester.dragUntilVisible(find.text('Error log'), find.byType(ListView).first, const Offset(0, -250));
    await tester.pump();
    expect(find.text('2 new'), findsOneWidget);
    await tester.tap(find.text('Error log'));
    await settle(tester);
    expect(find.text('two'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await settle(tester, rounds: 30);
    expect(find.text('Errors recorded on this device'), findsOneWidget);
    expect(find.text('2 new'), findsNothing);
    await unmount(tester);
  });
}
