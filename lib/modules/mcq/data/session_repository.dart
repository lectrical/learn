import 'dart:convert';
import 'dart:math';

import 'package:bank_format/bank_format.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/clock.dart';
import '../engine/scoring.dart';
import '../engine/place_choices.dart';
import '../engine/selection.dart';
import '../engine/session_clock.dart';
import '../engine/snapshot.dart';
import 'progress_db.dart';

enum SessionMode { practice, mock }

/// A session with its items and snapshots, in position order.
class SessionView {
  const SessionView(this.session, this.items, this.snapshots, this.clock);

  final Session session;
  final List<SessionItem> items;
  final List<QuestionSnapshot> snapshots;
  final SessionClock clock;

  SessionMode get mode => SessionMode.values.byName(session.mode);
  bool get isFinished => session.status == 'finished';
}

/// Stores practice and mock test sessions and everything learners do in them.
class SessionRepository {
  SessionRepository(this._db, this._now, this._rng);

  final ProgressDb _db;
  final DateTime Function() _now;
  final Random _rng;
  static const _uuid = Uuid();

  /// Starts a session. Throws `StateError('session-exists')` if one is
  /// already open (active or paused) for [mode]. With [shuffleAnswers] each
  /// question's answers are shuffled; the order is saved with the session.
  Future<String> start({
    required SessionMode mode,
    required String bankId,
    String? testId,
    required String title,
    required List<Picked> picked,
    int? limitSeconds,
    int? passMarkPercent,
    bool shuffleAnswers = false,
    Bank? bank,
    PlaceDrill drill = PlaceDrill.off,
  }) async {
    // Mock tests are like the exam: no steps before the answers.
    final steps = mode == SessionMode.practice ? drill : PlaceDrill.off;
    if (await _openSession(mode) != null) throw StateError('session-exists');
    final id = _uuid.v4();
    final now = _now();
    await _db.transaction(() async {
      await _db.into(_db.sessions).insert(SessionsCompanion.insert(
            id: id,
            mode: mode.name,
            bankId: bankId,
            testId: Value(testId),
            title: title,
            createdAt: now,
            runningSince: Value(now),
            limitSeconds: Value(limitSeconds),
            passMarkPercent: Value(passMarkPercent),
            status: 'active',
          ));
      for (var i = 0; i < picked.length; i++) {
        final p = picked[i];
        await _db.into(_db.sessionItems).insert(SessionItemsCompanion.insert(
              id: _uuid.v4(),
              sessionId: id,
              position: i,
              questionId: p.question.id,
              sectionId: Value(p.sectionId),
              snapshotJson: jsonEncode(snapshotOf(bankId, p.question, _rng, shuffle: shuffleAnswers, bank: bank, drill: steps).toJson()),
            ));
      }
    });
    return id;
  }

  Future<void> discard(String sessionId) => _db.transaction(() async {
        await (_db.delete(_db.sessionItems)..where((t) => t.sessionId.equals(sessionId))).go();
        await (_db.delete(_db.sessions)..where((t) => t.id.equals(sessionId))).go();
      });

  Future<SessionView> load(String sessionId) async {
    final session = await (_db.select(_db.sessions)..where((t) => t.id.equals(sessionId))).getSingle();
    final items = await (_db.select(_db.sessionItems)
          ..where((t) => t.sessionId.equals(sessionId))
          ..orderBy([(t) => OrderingTerm(expression: t.position)]))
        .get();
    return SessionView(
      session,
      items,
      [for (final i in items) QuestionSnapshot.fromJson(jsonDecode(i.snapshotJson) as Map<String, Object?>)],
      _clockOf(session),
    );
  }

  /// Records an answer. In practice the first answer is final; in a mock it
  /// can be changed until the test is finished.
  Future<void> answer(String itemId, int chosenIndex, {required int timeMs}) async {
    final item = await _item(itemId);
    final session = await _session(item.sessionId);
    if (session.status == 'finished') return;
    if (session.mode == SessionMode.practice.name && item.chosenIndex != null) return;
    final snapshot = QuestionSnapshot.fromJson(jsonDecode(item.snapshotJson) as Map<String, Object?>);
    await (_db.update(_db.sessionItems)..where((t) => t.id.equals(itemId))).write(SessionItemsCompanion(
      chosenIndex: Value(chosenIndex),
      isCorrect: Value(chosenIndex == snapshot.correctIndex),
      timeMs: Value(timeMs),
      answeredAt: Value(_now()),
      // An answer given before version 2 has no saved first choice: it is the
      // one being changed now.
      firstChosenIndex: Value(item.firstChosenIndex ?? item.chosenIndex ?? chosenIndex),
    ));
  }

  /// Records that the hint was shown. Hints never appear in mock tests.
  Future<void> useHint(String itemId) async {
    final item = await _item(itemId);
    final session = await _session(item.sessionId);
    if (session.mode == SessionMode.mock.name) throw StateError('no-hints-in-mock');
    await (_db.update(_db.sessionItems)..where((t) => t.id.equals(itemId)))
        .write(const SessionItemsCompanion(hintUsed: Value(true)));
  }

  /// Shows one more step of the "Where to look" hint. Practice only.
  Future<void> useHintStep(String itemId) async {
    final item = await _item(itemId);
    final session = await _session(item.sessionId);
    if (session.mode == SessionMode.mock.name) throw StateError('no-hints-in-mock');
    // Counted in the database, so two quick taps make two steps.
    await (_db.update(_db.sessionItems)..where((t) => t.id.equals(itemId))).write(
      RawValuesInsertable<SessionItem>({
        'hint_used': const Constant(true),
        'hint_steps': _db.sessionItems.hintSteps + const Constant(1),
      }),
    );
  }

  /// Records that the learner checked the key words.
  Future<void> checkKeys(String itemId) => (_db.update(_db.sessionItems)..where((t) => t.id.equals(itemId)))
      .write(const SessionItemsCompanion(keysChecked: Value(true)));

  /// Records the chapter picked. The first pick is final.
  Future<void> pickChapter(String itemId, String id) =>
      (_db.update(_db.sessionItems)..where((t) => t.id.equals(itemId) & t.chapterChoice.isNull()))
          .write(SessionItemsCompanion(chapterChoice: Value(id)));

  /// Records the section picked. The first pick is final.
  Future<void> pickSection(String itemId, String id) =>
      (_db.update(_db.sessionItems)..where((t) => t.id.equals(itemId) & t.sectionChoice.isNull()))
          .write(SessionItemsCompanion(sectionChoice: Value(id)));

  Future<void> setFlag(String itemId, bool flagged) =>
      (_db.update(_db.sessionItems)..where((t) => t.id.equals(itemId))).write(SessionItemsCompanion(flagged: Value(flagged)));

  Future<void> setCurrentIndex(String sessionId, int index) =>
      (_db.update(_db.sessions)..where((t) => t.id.equals(sessionId))).write(SessionsCompanion(currentIndex: Value(index)));

  Future<void> pause(String sessionId) async {
    final s = await _session(sessionId);
    if (s.status != 'active') return;
    await _writeClock(sessionId, _clockOf(s).pause(_now()), 'paused');
  }

  Future<void> resume(String sessionId) async {
    final s = await _session(sessionId);
    if (s.status != 'paused') return;
    await _writeClock(sessionId, _clockOf(s).resume(_now()), 'active');
  }

  /// Finishes and scores a session. Calling it again changes nothing.
  Future<Score> finish(String sessionId) async {
    final v = await load(sessionId);
    final result = score(
      [for (final i in v.items) (isCorrect: i.isCorrect, sectionId: i.sectionId, hintUsed: i.hintUsed)],
      passMarkPercent: v.session.passMarkPercent,
    );
    if (v.isFinished) return result;
    final now = _now();
    final clock = v.clock.pause(now);
    await (_db.update(_db.sessions)..where((t) => t.id.equals(sessionId))).write(SessionsCompanion(
      status: const Value('finished'),
      finishedAt: Value(now),
      elapsedMs: Value(clock.elapsedBefore.inMilliseconds),
      runningSince: const Value(null),
      scorePercent: Value(result.percent),
      passed: Value(result.passed),
    ));
    return result;
  }

  /// Ends an unfinished practice session, keeping its answers: the questions
  /// not answered are dropped and the rest are scored. With no answers the
  /// session is deleted.
  Future<void> endEarly(String sessionId) async {
    final session = await _session(sessionId);
    if (session.status == 'finished') return;
    if (!await hasAnswers(sessionId)) return discard(sessionId);
    await _db.transaction(() async {
      await (_db.delete(_db.sessionItems)..where((t) => t.sessionId.equals(sessionId) & t.chosenIndex.isNull())).go();
      await (_db.update(_db.sessions)..where((t) => t.id.equals(sessionId)))
          .write(const SessionsCompanion(endedEarly: Value(true)));
      await finish(sessionId);
    });
  }

  Future<bool> hasAnswers(String sessionId) async => (await load(sessionId)).items.any((i) => i.chosenIndex != null);

  /// How many of a session's questions were right, out of how many.
  Future<({int right, int total})> tally(String sessionId) async {
    final items = (await load(sessionId)).items;
    return (right: items.where((i) => i.isCorrect == true).length, total: items.length);
  }

  /// The open (active or paused) session for [mode], if any.
  Future<SessionView?> findOpen(SessionMode mode) async {
    final s = await _openSession(mode);
    return s == null ? null : load(s.id);
  }

  /// Pauses every running session; a mock whose time has run out is
  /// finished instead. Called at launch and when the app is backgrounded.
  Future<void> pauseAllActive({DateTime? lastSeen}) async {
    final active = await (_db.select(_db.sessions)..where((t) => t.status.equals('active'))).get();
    final now = _now();
    for (final s in active) {
      // Count time only up to when the session was last on screen: after
      // that the app was closed or crashed.
      final since = s.runningSince;
      final at = lastSeen != null && lastSeen.isBefore(now) && since != null && lastSeen.isAfter(since) ? lastSeen : now;
      final clock = _clockOf(s).pause(at);
      if (s.mode == SessionMode.mock.name && clock.expired(at)) {
        await _writeClock(s.id, clock, 'active');
        await finish(s.id);
      } else {
        await _writeClock(s.id, clock, 'paused');
      }
    }
  }

  Stream<List<Session>> watchFinished() => (_db.select(_db.sessions)
        ..where((t) => t.status.equals('finished'))
        ..orderBy([(t) => OrderingTerm(expression: t.finishedAt, mode: OrderingMode.desc)]))
      .watch();

  Future<void> toggleBookmark(String bankId, String questionId) async {
    final existing = await (_db.select(_db.bookmarks)
          ..where((t) => t.bankId.equals(bankId) & t.questionId.equals(questionId)))
        .getSingleOrNull();
    if (existing != null) {
      await (_db.delete(_db.bookmarks)..where((t) => t.bankId.equals(bankId) & t.questionId.equals(questionId))).go();
    } else {
      await _db.into(_db.bookmarks).insert(BookmarksCompanion.insert(bankId: bankId, questionId: questionId, createdAt: _now()));
    }
  }

  Future<Set<String>> bookmarks(String bankId) async {
    final rows = await (_db.select(_db.bookmarks)..where((t) => t.bankId.equals(bankId))).get();
    return {for (final r in rows) r.questionId};
  }

  Stream<Set<String>> watchBookmarks(String bankId) => (_db.select(_db.bookmarks)..where((t) => t.bankId.equals(bankId)))
      .watch()
      .map((rows) => {for (final r in rows) r.questionId});

  Future<void> addReport({required String bankId, required String questionId, required String note}) =>
      _db.into(_db.reports).insert(ReportsCompanion.insert(
            id: _uuid.v4(),
            bankId: bankId,
            questionId: questionId,
            note: note,
            createdAt: _now(),
          ));

  Stream<List<Report>> watchReports() => (_db.select(_db.reports)
        ..orderBy([(t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc)]))
      .watch();

  Future<Session?> _openSession(SessionMode mode) => (_db.select(_db.sessions)
        ..where((t) => t.mode.equals(mode.name) & t.status.isIn(['active', 'paused']))
        ..orderBy([(t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc)])
        ..limit(1))
      .getSingleOrNull();

  Future<Session> _session(String id) => (_db.select(_db.sessions)..where((t) => t.id.equals(id))).getSingle();

  Future<SessionItem> _item(String id) => (_db.select(_db.sessionItems)..where((t) => t.id.equals(id))).getSingle();

  SessionClock _clockOf(Session s) => SessionClock(
        elapsedBefore: Duration(milliseconds: s.elapsedMs),
        runningSince: s.runningSince,
        limit: s.limitSeconds == null ? null : Duration(seconds: s.limitSeconds!),
      );

  Future<void> _writeClock(String sessionId, SessionClock clock, String status) =>
      (_db.update(_db.sessions)..where((t) => t.id.equals(sessionId))).write(SessionsCompanion(
        status: Value(status),
        elapsedMs: Value(clock.elapsedBefore.inMilliseconds),
        runningSince: Value(clock.runningSince),
      ));
}

final sessionRepositoryProvider = Provider<SessionRepository>(
  (ref) => SessionRepository(ref.watch(progressDbProvider), ref.watch(clockProvider), Random()),
);
