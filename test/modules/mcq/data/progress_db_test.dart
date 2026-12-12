import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/data/progress_db.dart';
import 'package:lectrical_learn/modules/mcq/data/session_repository.dart';

/// The session tables as version 1 of the app made them.
const v1Tables = '''
CREATE TABLE sessions (id TEXT NOT NULL PRIMARY KEY, mode TEXT NOT NULL, bank_id TEXT NOT NULL, test_id TEXT,
  title TEXT NOT NULL, created_at TEXT NOT NULL, elapsed_ms INTEGER NOT NULL DEFAULT 0, running_since TEXT,
  limit_seconds INTEGER, pass_mark_percent INTEGER, status TEXT NOT NULL, current_index INTEGER NOT NULL DEFAULT 0,
  finished_at TEXT, score_percent REAL, passed INTEGER);
CREATE TABLE session_items (id TEXT NOT NULL PRIMARY KEY, session_id TEXT NOT NULL, position INTEGER NOT NULL,
  question_id TEXT NOT NULL, section_id TEXT, snapshot_json TEXT NOT NULL, chosen_index INTEGER, is_correct INTEGER,
  flagged INTEGER NOT NULL DEFAULT 0, hint_used INTEGER NOT NULL DEFAULT 0, time_ms INTEGER NOT NULL DEFAULT 0);
CREATE TABLE bookmarks (bank_id TEXT NOT NULL, question_id TEXT NOT NULL, created_at TEXT NOT NULL,
  PRIMARY KEY (bank_id, question_id));
CREATE TABLE reports (id TEXT NOT NULL PRIMARY KEY, bank_id TEXT NOT NULL, question_id TEXT NOT NULL,
  note TEXT NOT NULL, created_at TEXT NOT NULL);
''';

const snapshot = '{"bankId":"b","questionId":"q-1","sectionId":"s","question":"Q","answers":["a","b","c"],"correctIndex":2}';

/// A version 1 database with one open mock test, answered "b".
///
/// [alreadyAdded] is how much of the upgrade was done before the app was stopped.
ProgressDb v1Database({List<String> alreadyAdded = const []}) => ProgressDb(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(v1Tables);
          raw.execute("INSERT INTO sessions (id, mode, bank_id, title, created_at, status) "
              "VALUES ('s1', 'mock', 'b', 'Mock', '2026-11-29T09:00:00.000Z', 'active')");
          raw.execute("INSERT INTO session_items (id, session_id, position, question_id, snapshot_json, chosen_index, is_correct) "
              "VALUES ('i1', 's1', 0, 'q-1', '$snapshot', 1, 0)");
          alreadyAdded.forEach(raw.execute);
          raw.execute('PRAGMA user_version = 1');
        },
      ),
    );

void main() {
  test('a version 1 database opens and keeps its rows', () async {
    final db = v1Database();
    addTearDown(db.close);
    final session = await db.select(db.sessions).getSingle();
    expect(session.title, 'Mock');
    expect(session.endedEarly, isNull);
    final item = await db.select(db.sessionItems).getSingle();
    expect(item.chosenIndex, 1);
    expect(item.answeredAt, isNull);
    expect(item.firstChosenIndex, isNull);
  });

  const steps = [
    'ALTER TABLE sessions ADD COLUMN ended_early INTEGER',
    'ALTER TABLE session_items ADD COLUMN answered_at TEXT',
    'ALTER TABLE session_items ADD COLUMN first_chosen_index INTEGER',
  ];
  for (var done = 1; done <= steps.length; done++) {
    test('an upgrade stopped after step $done is finished next time', () async {
      final db = v1Database(alreadyAdded: steps.sublist(0, done));
      addTearDown(db.close);
      expect((await db.select(db.sessions).getSingle()).title, 'Mock');
      final item = await db.select(db.sessionItems).getSingle();
      expect((item.answeredAt, item.firstChosenIndex), (null, null));
    });
  }

  test('upgrading adds the place columns', () async {
    final db = v1Database();
    addTearDown(db.close);
    final item = await db.select(db.sessionItems).getSingle();
    expect(item.keysChecked, isFalse);
    expect((item.chapterChoice, item.sectionChoice), (null, null));
    expect(item.hintSteps, 0);
  });

  test('a version 2 database is upgraded to add the place columns', () async {
    final db = ProgressDb(NativeDatabase.memory(setup: (raw) {
      raw.execute(v1Tables);
      steps.forEach(raw.execute);
      raw.execute("INSERT INTO sessions (id, mode, bank_id, title, created_at, status) "
          "VALUES ('s1', 'practice', 'b', 'P', '2026-11-29T09:00:00.000Z', 'active')");
      raw.execute("INSERT INTO session_items (id, session_id, position, question_id, snapshot_json) "
          "VALUES ('i1', 's1', 0, 'q-1', '$snapshot')");
      raw.execute('PRAGMA user_version = 2');
    }));
    addTearDown(db.close);
    final item = await db.select(db.sessionItems).getSingle();
    expect(item.hintSteps, 0);
    expect(item.chapterChoice, isNull);
  });

  test('the first choice survives an upgrade halfway through a mock', () async {
    final db = v1Database();
    addTearDown(db.close);
    final now = DateTime.utc(2026, 12, 3, 12);
    await SessionRepository(db, () => now, Random(1)).answer('i1', 2, timeMs: 5);
    final item = await db.select(db.sessionItems).getSingle();
    expect(item.firstChosenIndex, 1);
    expect(item.chosenIndex, 2);
    expect(item.isCorrect, isTrue);
    expect(item.answeredAt!.toUtc(), now);
  });
}
