/// A session's timer. Time only counts while it is running, so pausing, or
/// leaving the app, never uses up a test's time.
class SessionClock {
  const SessionClock({required this.elapsedBefore, this.runningSince, this.limit});

  /// Time used before the current run started.
  final Duration elapsedBefore;

  /// When the current run started, or null while paused.
  final DateTime? runningSince;

  /// The time limit, or null for none.
  final Duration? limit;

  bool get isRunning => runningSince != null;

  Duration elapsed(DateTime now) {
    final since = runningSince;
    if (since == null) return elapsedBefore;
    final run = now.difference(since);
    return elapsedBefore + (run.isNegative ? Duration.zero : run);
  }

  /// Time left, never below zero, or null when there is no limit.
  Duration? remaining(DateTime now) {
    final l = limit;
    if (l == null) return null;
    final left = l - elapsed(now);
    return left.isNegative ? Duration.zero : left;
  }

  bool expired(DateTime now) => limit != null && elapsed(now) >= limit!;

  SessionClock pause(DateTime now) =>
      isRunning ? SessionClock(elapsedBefore: elapsed(now), limit: limit) : this;

  SessionClock resume(DateTime now) =>
      isRunning ? this : SessionClock(elapsedBefore: elapsedBefore, runningSince: now, limit: limit);
}
