import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:archive/archive.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/data/progress_backup.dart';
import 'package:lectrical_learn/modules/mcq/data/progress_db.dart';
import 'package:lectrical_learn/modules/mcq/data/session_repository.dart';
import 'package:lectrical_learn/modules/mcq/engine/selection.dart';
import 'package:path/path.dart' as p;

import '../../../helpers/fixture_bank.dart';

late ProgressDb db;
late Directory temp;
final now = DateTime.utc(2026, 11, 29, 9, 30);

ProgressBackup backup() => ProgressBackup(db, () => now, tempDir: () async => temp);

Future<Map<String, int>> counts() async => {
      'sessions': (await db.select(db.sessions).get()).length,
      'items': (await db.select(db.sessionItems).get()).length,
      'bookmarks': (await db.select(db.bookmarks).get()).length,
      'reports': (await db.select(db.reports).get()).length,
    };

Future<void> seed() async {
  final repo = SessionRepository(db, () => now, Random(1));
  final bank = syntheticBank(perSection: 2);
  final id = await repo.start(
    mode: SessionMode.mock,
    bankId: 'synthetic',
    title: 'Mock',
    picked: [for (final q in bank.allQuestions.take(3)) Picked(q, q.sectionId)],
    limitSeconds: 600,
    passMarkPercent: 60,
  );
  final v = await repo.load(id);
  await repo.answer(v.items.first.id, v.snapshots.first.correctIndex, timeMs: 1234);
  await repo.setFlag(v.items[1].id, true);
  await repo.finish(id);
  await repo.toggleBookmark('synthetic', bank.allQuestions.first.id);
  await repo.addReport(bankId: 'synthetic', questionId: bank.allQuestions.first.id, note: 'Typo');
}

File writeZip(String name, Map<String, List<int>> files) {
  final archive = Archive();
  files.forEach((path, bytes) => archive.addFile(ArchiveFile(path, bytes.length, bytes)));
  return File(p.join(temp.path, name))..writeAsBytesSync(ZipEncoder().encode(archive));
}

void main() {
  setUp(() {
    db = ProgressDb(NativeDatabase.memory());
    temp = Directory.systemTemp.createTempSync('progress_backup_test_');
  });
  tearDown(() async {
    await db.close();
    temp.deleteSync(recursive: true);
  });

  test('a backup from version 1 of the app imports', () async {
    await seed();
    final file = await backup().export();
    final data = jsonDecode(utf8.decode(ZipDecoder().decodeBytes(file.readAsBytesSync()).findFile('progress.json')!.content))
        as Map<String, Object?>;
    data['schemaVersion'] = 1;
    final tables = data['tables'] as Map<String, Object?>;
    for (final row in (tables['sessions'] as List).cast<Map<String, Object?>>()) {
      row.remove('endedEarly');
    }
    for (final row in (tables['sessionItems'] as List).cast<Map<String, Object?>>()) {
      row
        ..remove('answeredAt')
        ..remove('firstChosenIndex');
    }
    await backup().import(writeZip('v1.zip', {'progress.json': utf8.encode(jsonEncode(data))}));
    final items = await db.select(db.sessionItems).get();
    expect(items, hasLength(3));
    expect(items.every((i) => i.answeredAt == null && i.firstChosenIndex == null), isTrue);
    expect((await db.select(db.sessions).getSingle()).endedEarly, isNull);
  });

  test('export then import round-trips all tables', () async {
    await seed();
    final before = {
      'sessions': await db.select(db.sessions).get(),
      'items': await db.select(db.sessionItems).get(),
      'bookmarks': await db.select(db.bookmarks).get(),
      'reports': await db.select(db.reports).get(),
    };
    final file = await backup().export();
    expect(p.basename(file.path), 'lectrical-progress-20261129-0930.zip');

    // Wipe, then restore.
    await db.delete(db.sessionItems).go();
    await db.delete(db.sessions).go();
    await db.delete(db.bookmarks).go();
    await db.delete(db.reports).go();
    await backup().import(file);

    expect(await db.select(db.sessions).get(), before['sessions']);
    expect(await db.select(db.sessionItems).get(), before['items']);
    expect(await db.select(db.bookmarks).get(), before['bookmarks']);
    expect(await db.select(db.reports).get(), before['reports']);
  });

  test('import replaces what was there', () async {
    await seed();
    final file = await backup().export();
    await SessionRepository(db, () => now, Random(2)).addReport(bankId: 'x', questionId: 'q-00000000', note: 'extra');
    await backup().import(file);
    expect((await counts())['reports'], 1);
  });

  Future<void> expectRejected(File file, String message) async {
    await seed();
    final before = await counts();
    await expectLater(
      backup().import(file),
      throwsA(isA<BackupFormatException>().having((e) => e.message, 'message', message)),
    );
    expect(await counts(), before);
  }

  test('rejects a file that is not a zip', () async {
    final file = File(p.join(temp.path, 'notes.zip'))..writeAsStringSync('hello');
    await expectRejected(file, 'This file is not a Lectrical Learn progress backup');
  });

  test('rejects a zip without progress.json', () async {
    await expectRejected(writeZip('other.zip', {'readme.txt': utf8.encode('hi')}),
        'This file is not a Lectrical Learn progress backup');
  });

  test('rejects a newer schema', () async {
    await expectRejected(
      writeZip('newer.zip', {
        'progress.json': utf8.encode(jsonEncode({'schemaVersion': 99, 'tables': <String, Object>{}})),
      }),
      'This backup is from a newer version of the app',
    );
  });

  test('rejects a damaged row', () async {
    await expectRejected(
      writeZip('damaged.zip', {
        'progress.json': utf8.encode(jsonEncode({
          'schemaVersion': 1,
          'tables': {
            'sessions': [
              {'id': 'x', 'mode': 42},
            ],
            'sessionItems': <Object>[],
            'bookmarks': <Object>[],
            'reports': <Object>[],
          },
        })),
      }),
      'This backup is damaged',
    );
  });
}
