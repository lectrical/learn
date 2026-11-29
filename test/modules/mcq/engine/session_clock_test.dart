import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/engine/session_clock.dart';

final t0 = DateTime.utc(2026, 11, 29, 9);

void main() {
  test('elapsed does not advance while paused', () {
    var c = SessionClock(elapsedBefore: Duration.zero, runningSince: t0);
    c = c.pause(t0.add(const Duration(seconds: 60)));
    expect(c.isRunning, isFalse);
    final later = t0.add(const Duration(hours: 1, seconds: 60));
    expect(c.elapsed(later), const Duration(seconds: 60));
    c = c.resume(later);
    expect(c.elapsed(later.add(const Duration(seconds: 30))), const Duration(seconds: 90));
  });

  test('remaining never negative and expiry', () {
    final c = SessionClock(elapsedBefore: Duration.zero, runningSince: t0, limit: const Duration(minutes: 10));
    expect(c.remaining(t0.add(const Duration(minutes: 4))), const Duration(minutes: 6));
    expect(c.expired(t0.add(const Duration(minutes: 4))), isFalse);
    expect(c.remaining(t0.add(const Duration(minutes: 30))), Duration.zero);
    expect(c.expired(t0.add(const Duration(minutes: 10))), isTrue);
  });

  test('no limit means no remaining time and never expires', () {
    final c = SessionClock(elapsedBefore: Duration.zero, runningSince: t0);
    expect(c.remaining(t0.add(const Duration(days: 1))), isNull);
    expect(c.expired(t0.add(const Duration(days: 1))), isFalse);
  });

  test('pause and resume are idempotent', () {
    final running = SessionClock(elapsedBefore: Duration.zero, runningSince: t0);
    expect(running.resume(t0.add(const Duration(seconds: 5))).runningSince, t0);
    final paused = running.pause(t0.add(const Duration(seconds: 5)));
    expect(paused.pause(t0.add(const Duration(seconds: 50))).elapsedBefore, const Duration(seconds: 5));
  });

  test('a clock moved backwards never gives negative time', () {
    final c = SessionClock(elapsedBefore: const Duration(seconds: 10), runningSince: t0);
    expect(c.elapsed(t0.subtract(const Duration(minutes: 5))), const Duration(seconds: 10));
  });
}
