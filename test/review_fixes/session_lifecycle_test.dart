import 'dart:math';

import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/data/progress_db.dart';
import 'package:lectrical_learn/modules/mcq/data/session_repository.dart';
import 'package:lectrical_learn/modules/mcq/engine/selection.dart';

import '../helpers/app_harness.dart';
import '../helpers/fixture_bank.dart';
import '../modules/mcq/learn/mock_flow_test.dart' show startMock;

Future<void> lifecycle(WidgetTester tester, List<AppLifecycleState> states) async {
  for (final s in states) {
    tester.binding.handleAppLifecycleStateChanged(s);
    await tester.pump();
  }
}

void main() {
  testWidgets('C2: coming back after time away shows Paused, not Time\'s up', (tester) async {
    usePhoneScreen(tester);
    final h = (await tester.runAsync(Harness.create))!;
    final id = await tester.runAsync(() => startMock(h, ['q-7f3a2c9e', 'q-aa11bb22'], limitSeconds: 600));
    await tester.pumpWidget(h.app('/mcq/session/$id'));
    await settle(tester);
    h.clock.advance(const Duration(minutes: 1));
    await lifecycle(tester, [AppLifecycleState.inactive, AppLifecycleState.hidden]);
    await settle(tester);
    h.clock.advance(const Duration(minutes: 20)); // a long phone call
    await lifecycle(tester, [AppLifecycleState.inactive, AppLifecycleState.resumed]);
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    expect(find.text("Time's up"), findsNothing);
    expect(find.text('Paused'), findsOneWidget);
    final v = await tester.runAsync(() => h.sessions.load(id!));
    expect(v!.session.status, 'paused');
    expect(v.clock.elapsed(h.clock.now), lessThan(const Duration(minutes: 2)));
    await unmount(tester);
  });

  testWidgets('I4: leaving the session screen pauses the session', (tester) async {
    usePhoneScreen(tester);
    final h = (await tester.runAsync(Harness.create))!;
    final id = await tester.runAsync(() => startMock(h, ['q-7f3a2c9e'], limitSeconds: 600));
    await tester.pumpWidget(h.app('/mcq/session/$id'));
    await settle(tester);
    await unmount(tester);
    final v = await tester.runAsync(() => h.sessions.load(id!));
    expect(v!.session.status, 'paused');
  });

  testWidgets('I5: the session screen records when it was last seen', (tester) async {
    usePhoneScreen(tester);
    final h = (await tester.runAsync(Harness.create))!;
    final id = await tester.runAsync(() => startMock(h, ['q-7f3a2c9e'], limitSeconds: 600));
    await tester.pumpWidget(h.app('/mcq/session/$id'));
    await settle(tester);
    h.clock.advance(const Duration(seconds: 30));
    await tester.pump(const Duration(seconds: 1));
    expect(h.settings.lastSeenAt, h.clock.now);
    await unmount(tester);
  });

  test('I5: time after the app was last seen is not counted at launch', () async {
    final db = ProgressDb(NativeDatabase.memory());
    addTearDown(db.close);
    final t0 = DateTime.utc(2026, 11, 29, 9);
    var now = t0;
    final repo = SessionRepository(db, () => now, Random(1));
    final bank = syntheticBank(perSection: 1);
    final id = await repo.start(
      mode: SessionMode.mock,
      bankId: 'synthetic',
      title: 'Mock',
      picked: [Picked(bank.allQuestions.first, 'a')],
      limitSeconds: 600,
    );
    now = t0.add(const Duration(hours: 1)); // the window was closed for an hour
    await repo.pauseAllActive(lastSeen: t0.add(const Duration(seconds: 60)));
    final v = await repo.load(id);
    expect(v.session.status, 'paused');
    expect(v.session.elapsedMs, 60000);
  });
}
