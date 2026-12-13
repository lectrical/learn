import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

part 'progress_db.g.dart';

/// One practice or mock test sitting.
class Sessions extends Table {
  TextColumn get id => text()();

  /// `practice` or `mock`.
  TextColumn get mode => text()();
  TextColumn get bankId => text()();
  TextColumn get testId => text().nullable()();
  TextColumn get title => text()();
  DateTimeColumn get createdAt => dateTime()();

  /// Time used before the current run (see SessionClock).
  IntColumn get elapsedMs => integer().withDefault(const Constant(0))();

  /// When the current run started; null while paused or finished.
  DateTimeColumn get runningSince => dateTime().nullable()();
  IntColumn get limitSeconds => integer().nullable()();
  IntColumn get passMarkPercent => integer().nullable()();

  /// `active`, `paused` or `finished`.
  TextColumn get status => text()();
  IntColumn get currentIndex => integer().withDefault(const Constant(0))();
  DateTimeColumn get finishedAt => dateTime().nullable()();
  RealColumn get scorePercent => real().nullable()();
  BoolColumn get passed => boolean().nullable()();

  /// True when the learner ended a practice session by starting another.
  /// Empty means no.
  BoolColumn get endedEarly => boolean().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// One question in a session, with a snapshot of how it was shown.
class SessionItems extends Table {
  TextColumn get id => text()();
  TextColumn get sessionId => text()();
  IntColumn get position => integer()();
  TextColumn get questionId => text()();

  /// The section results are grouped under for this session.
  TextColumn get sectionId => text().nullable()();
  TextColumn get snapshotJson => text()();

  /// Index into the snapshot's answers, or null if unanswered.
  IntColumn get chosenIndex => integer().nullable()();
  BoolColumn get isCorrect => boolean().nullable()();
  BoolColumn get flagged => boolean().withDefault(const Constant(false))();
  BoolColumn get hintUsed => boolean().withDefault(const Constant(false))();
  IntColumn get timeMs => integer().withDefault(const Constant(0))();

  /// When the question was answered (the latest change, in a mock test).
  /// Empty for answers given before version 2.
  DateTimeColumn get answeredAt => dateTime().nullable()();

  /// The first answer picked. In a mock test the answer can change, so this
  /// may differ from [chosenIndex]. Empty for answers given before version 2.
  IntColumn get firstChosenIndex => integer().nullable()();

  /// Where to look: whether the key words were checked, the chapter and
  /// section picked (place ids), and how many steps of the hint were shown.
  BoolColumn get keysChecked => boolean().withDefault(const Constant(false))();
  TextColumn get chapterChoice => text().nullable()();
  TextColumn get sectionChoice => text().nullable()();
  IntColumn get hintSteps => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class Bookmarks extends Table {
  TextColumn get bankId => text()();
  TextColumn get questionId => text()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {bankId, questionId};
}

/// "Report a problem" notes sent from the phone.
class Reports extends Table {
  TextColumn get id => text()();
  TextColumn get bankId => text()();
  TextColumn get questionId => text()();
  TextColumn get note => text()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [Sessions, SessionItems, Bookmarks, Reports])
class ProgressDb extends _$ProgressDb {
  ProgressDb(super.e);

  /// The database file in the app's storage.
  ProgressDb.open() : super(driftDatabase(name: 'lectrical_progress'));

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await _addColumn(m, sessions, sessions.endedEarly);
            await _addColumn(m, sessionItems, sessionItems.answeredAt);
            await _addColumn(m, sessionItems, sessionItems.firstChosenIndex);
          }
          if (from < 3) {
            await _addColumn(m, sessionItems, sessionItems.keysChecked);
            await _addColumn(m, sessionItems, sessionItems.chapterChoice);
            await _addColumn(m, sessionItems, sessionItems.sectionChoice);
            await _addColumn(m, sessionItems, sessionItems.hintSteps);
          }
        },
      );

  /// Adds a column unless it is already there: the app may have been stopped
  /// partway through this upgrade last time.
  Future<void> _addColumn(Migrator m, TableInfo table, GeneratedColumn column) async {
    final existing = await customSelect("PRAGMA table_info('${table.actualTableName}')").get();
    if (existing.any((row) => row.read<String>('name') == column.name)) return;
    await m.addColumn(table, column);
  }
}

final progressDbProvider = Provider<ProgressDb>((ref) {
  final db = ProgressDb.open();
  ref.onDispose(db.close);
  return db;
});
