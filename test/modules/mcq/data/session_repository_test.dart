import 'dart:math';

import 'package:bank_format/bank_format.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/data/progress_db.dart';
import 'package:lectrical_learn/modules/mcq/data/session_repository.dart';
import 'package:lectrical_learn/modules/mcq/engine/place_choices.dart';
import 'package:lectrical_learn/modules/mcq/engine/selection.dart';

import '../../../helpers/fixture_bank.dart';

class FakeClock {
  DateTime now = DateTime.utc(2026, 11, 29, 9);
  void advance(Duration d) => now = now.add(d);
}

late ProgressDb db;
late FakeClock clock;
late SessionRepository repo;

Future<String> startWith({
  SessionMode mode = SessionMode.practice,
  int? limitSeconds,
  int? passMarkPercent,
  List<String>? sections,
}) async {
  final bank = syntheticBank(perSection: 2);
  final picked = pickQuestions(bank, [SectionRequest(sectionIds: (sections ?? ['b']).toSet())], random: false).picked;
  return repo.start(
    mode: mode,
    bankId: 'synthetic',
    title: 'Test',
    picked: picked,
    limitSeconds: limitSeconds,
    passMarkPercent: passMarkPercent,
  );
}

/// The display index of the correct answer for item [i].
Future<int> correctIndex(String sessionId, int i) async => (await repo.load(sessionId)).snapshots[i].correctIndex;

void main() {
  setUp(() {
    db = ProgressDb(NativeDatabase.memory());
    clock = FakeClock();
    repo = SessionRepository(db, () => clock.now, Random(1));
  });
  tearDown(() => db.close());

  test('start stores snapshots in picked order', () async {
    final id = await startWith();
    final v = await repo.load(id);
    expect(v.items.map((i) => i.position), [0, 1]);
    expect(v.snapshots.map((s) => s.question), ['b question 0', 'b question 1']);
    expect(v.session.status, 'active');
    expect(v.clock.isRunning, isTrue);
  });

  test('answers keep the bank order unless the session shuffles them', () async {
    final bank = await fixtureBank();
    final q = bank.questionById('q-7f3a2c9e')!;
    final written = q.answers.map((a) => a.text).toList();
    Future<List<String>> shown({required bool shuffle, required SessionMode mode}) async {
      final id = await repo.start(
        mode: mode,
        bankId: 'bs7671',
        title: 'Test',
        picked: [for (var i = 0; i < 8; i++) Picked(q, q.sectionId)],
        limitSeconds: mode == SessionMode.mock ? 600 : null,
        shuffleAnswers: shuffle,
      );
      return [for (final s in (await repo.load(id)).snapshots) s.answers.join('|')];
    }

    expect((await shown(shuffle: false, mode: SessionMode.practice)).toSet(), {written.join('|')});
    expect((await shown(shuffle: true, mode: SessionMode.mock)).toSet().length, greaterThan(1));
  });

  group('where to look', () {
    Bank placed() {
      final b = syntheticBank(perSection: 2);
      var n = 0;
      final refs = ['411.3.3', '433.1', '461.1', '533.1', '537.1', '523.1'];
      return Bank(
        meta: b.meta,
        sections: b.sections,
        folder: b.folder,
        tests: const [],
        questionsBySection: {
          for (final e in b.questionsBySection.entries)
            e.key: [for (final q in e.value) q.copyWith(reference: () => 'BS 7671 Reg ${refs[n++ % refs.length]}')],
        },
      );
    }

    Future<String> startDrill() {
      final bank = placed();
      return repo.start(
        mode: SessionMode.practice,
        bankId: 'synthetic',
        title: 'Drill',
        picked: pickQuestions(bank, [SectionRequest(sectionIds: {'a', 'a-child', 'b'})], random: false).picked,
        bank: bank,
        drill: PlaceDrill.chapterAndSection,
      );
    }

    test('a session started with the drill freezes its choices', () async {
      final id = await startDrill();
      final first = await repo.load(id);
      final again = await repo.load(id);
      expect(first.snapshots.first.chapterStep, isNotNull);
      expect(again.snapshots.first.chapterStep!.choices, first.snapshots.first.chapterStep!.choices);
    });

    test('picking a chapter is kept and cannot change', () async {
      final id = await startDrill();
      final item = (await repo.load(id)).items.first;
      await repo.pickChapter(item.id, '43');
      await repo.pickChapter(item.id, '41');
      await repo.pickSection(item.id, '433');
      await repo.checkKeys(item.id);
      final after = (await repo.load(id)).items.first;
      expect(after.chapterChoice, '43');
      expect(after.sectionChoice, '433');
      expect(after.keysChecked, isTrue);
    });

    test('hint steps count up and mark the hint used', () async {
      final id = await startDrill();
      final item = (await repo.load(id)).items.first;
      await repo.useHintStep(item.id);
      await repo.useHintStep(item.id);
      final after = (await repo.load(id)).items.first;
      expect(after.hintSteps, 2);
      expect(after.hintUsed, isTrue);
    });

    test('a mock never gets steps', () async {
      final bank = placed();
      final id = await repo.start(
        mode: SessionMode.mock,
        bankId: 'synthetic',
        title: 'Mock',
        picked: pickQuestions(bank, [SectionRequest(sectionIds: {'b'})], random: false).picked,
        bank: bank,
        drill: PlaceDrill.chapterAndSection,
      );
      expect((await repo.load(id)).snapshots.every((s) => s.chapterStep == null), isTrue);
    });
  });

  test('start rejects second open session per mode', () async {
    await startWith();
    expect(() => startWith(), throwsA(isA<StateError>().having((e) => e.message, 'message', 'session-exists')));
    await startWith(mode: SessionMode.mock, limitSeconds: 60);
  });

  test('practice answer locks', () async {
    final id = await startWith();
    final item = (await repo.load(id)).items.first;
    final right = await correctIndex(id, 0);
    await repo.answer(item.id, right, timeMs: 1000);
    await repo.answer(item.id, 1 - right, timeMs: 2000);
    final after = (await repo.load(id)).items.first;
    expect(after.chosenIndex, right);
    expect(after.isCorrect, isTrue);
    expect(after.timeMs, 1000);
  });

  test('mock answer can change', () async {
    final id = await startWith(mode: SessionMode.mock, limitSeconds: 600);
    final item = (await repo.load(id)).items.first;
    final right = await correctIndex(id, 0);
    await repo.answer(item.id, right, timeMs: 1000);
    await repo.answer(item.id, 1 - right, timeMs: 2000);
    final after = (await repo.load(id)).items.first;
    expect(after.chosenIndex, 1 - right);
    expect(after.isCorrect, isFalse);
  });

  test('useHint throws in mock and records in practice', () async {
    final mock = await startWith(mode: SessionMode.mock, limitSeconds: 600);
    final mockItem = (await repo.load(mock)).items.first;
    expect(() => repo.useHint(mockItem.id),
        throwsA(isA<StateError>().having((e) => e.message, 'message', 'no-hints-in-mock')));
    final practice = await startWith();
    final item = (await repo.load(practice)).items.first;
    await repo.useHint(item.id);
    expect((await repo.load(practice)).items.first.hintUsed, isTrue);
  });

  test('pause and resume keep time only while running', () async {
    final id = await startWith(mode: SessionMode.mock, limitSeconds: 600);
    clock.advance(const Duration(seconds: 60));
    await repo.pause(id);
    clock.advance(const Duration(hours: 2));
    var v = await repo.load(id);
    expect(v.session.status, 'paused');
    expect(v.clock.elapsed(clock.now), const Duration(seconds: 60));
    await repo.resume(id);
    clock.advance(const Duration(seconds: 30));
    v = await repo.load(id);
    expect(v.session.status, 'active');
    expect(v.clock.elapsed(clock.now), const Duration(seconds: 90));
  });

  test('active session found on launch is paused', () async {
    final id = await startWith();
    clock.advance(const Duration(seconds: 45));
    await repo.pauseAllActive();
    clock.advance(const Duration(days: 1));
    final v = await repo.load(id);
    expect(v.session.status, 'paused');
    expect(v.session.runningSince, isNull);
    expect(v.session.elapsedMs, 45000);
    expect((await repo.findOpen(SessionMode.practice))!.session.id, id);
  });

  test('expired mock is finished by pauseAllActive', () async {
    final id = await startWith(mode: SessionMode.mock, limitSeconds: 60, passMarkPercent: 50);
    final item = (await repo.load(id)).items.first;
    await repo.answer(item.id, await correctIndex(id, 0), timeMs: 500);
    clock.advance(const Duration(minutes: 5));
    await repo.pauseAllActive();
    final v = await repo.load(id);
    expect(v.session.status, 'finished');
    expect(v.session.scorePercent, 50.0);
    expect(v.session.passed, isTrue);
    expect(await repo.findOpen(SessionMode.mock), isNull);
  });

  test('finish scores unanswered as wrong and is idempotent', () async {
    final id = await startWith(mode: SessionMode.mock, limitSeconds: 600, passMarkPercent: 60);
    final item = (await repo.load(id)).items.first;
    await repo.answer(item.id, await correctIndex(id, 0), timeMs: 500);
    final s = await repo.finish(id);
    expect(s.correct, 1);
    expect(s.total, 2);
    expect(s.percent, 50.0);
    expect(s.passed, isFalse);
    final finishedAt = (await repo.load(id)).session.finishedAt;
    clock.advance(const Duration(minutes: 1));
    final again = await repo.finish(id);
    expect(again.percent, 50.0);
    expect((await repo.load(id)).session.finishedAt, finishedAt);
  });

  test('an answer saves when it was given and the first choice', () async {
    final id = await startWith(mode: SessionMode.mock, limitSeconds: 600);
    final item = (await repo.load(id)).items.first;
    await repo.answer(item.id, 0, timeMs: 1);
    clock.advance(const Duration(seconds: 40));
    await repo.answer(item.id, 1, timeMs: 1);
    final after = (await repo.load(id)).items.first;
    expect(after.firstChosenIndex, 0);
    expect(after.chosenIndex, 1);
    expect(after.answeredAt!.toUtc(), clock.now);
  });

  group('ending a practice session early', () {
    test('keeps the answers and scores only those', () async {
      final bank = syntheticBank(perSection: 20);
      final picked = pickQuestions(bank, [const SectionRequest(sectionIds: {'b'})], random: false).picked;
      final id = await repo.start(mode: SessionMode.practice, bankId: 'synthetic', title: 'P', picked: picked);
      final v = await repo.load(id);
      for (var i = 0; i < 8; i++) {
        final right = v.snapshots[i].correctIndex;
        await repo.answer(v.items[i].id, i < 5 ? right : 1 - right, timeMs: 1);
      }
      await repo.endEarly(id);
      final after = await repo.load(id);
      expect(after.session.status, 'finished');
      expect(after.session.endedEarly, isTrue);
      expect(after.session.scorePercent, 62.5);
      expect(after.items, hasLength(8));
      expect(after.items.where((i) => i.isCorrect == true), hasLength(5));
      expect(await repo.findOpen(SessionMode.practice), isNull);
    });

    test('with no answers deletes the session', () async {
      final id = await startWith();
      await repo.endEarly(id);
      expect(await db.select(db.sessions).get(), isEmpty);
      expect(await db.select(db.sessionItems).get(), isEmpty);
    });

    test('counts no paused time', () async {
      final id = await startWith();
      final v = await repo.load(id);
      await repo.answer(v.items.first.id, 0, timeMs: 1);
      clock.advance(const Duration(seconds: 30));
      await repo.pause(id);
      clock.advance(const Duration(days: 2));
      await repo.endEarly(id);
      expect((await repo.load(id)).session.elapsedMs, 30000);
    });

    test('a finished session is left alone', () async {
      final id = await startWith();
      await repo.finish(id);
      await repo.endEarly(id);
      final after = await repo.load(id);
      expect(after.session.endedEarly, isNull);
      expect(after.items, hasLength(2));
    });
  });

  test('bookmarks toggle', () async {
    await repo.toggleBookmark('synthetic', 'q-00000001');
    expect(await repo.watchBookmarks('synthetic').first, {'q-00000001'});
    expect(await repo.bookmarks('synthetic'), {'q-00000001'});
    await repo.toggleBookmark('synthetic', 'q-00000001');
    expect(await repo.watchBookmarks('synthetic').first, isEmpty);
  });

  test('reports are stored', () async {
    await repo.addReport(bankId: 'synthetic', questionId: 'q-00000001', note: 'Typo in answer B');
    final reports = await repo.watchReports().first;
    expect(reports.single.note, 'Typo in answer B');
  });

  test('discard removes the session', () async {
    final id = await startWith();
    await repo.discard(id);
    expect(await repo.findOpen(SessionMode.practice), isNull);
    await startWith();
  });

  test('watchFinished lists newest first', () async {
    final a = await startWith();
    await repo.finish(a);
    clock.advance(const Duration(minutes: 1));
    final b = await startWith();
    await repo.finish(b);
    expect((await repo.watchFinished().first).map((s) => s.id), [b, a]);
  });
}
