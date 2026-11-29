import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;

import 'progress_db.dart';

class BackupFormatException implements Exception {
  const BackupFormatException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Exports and imports a device's progress (sessions, answers, bookmarks and
/// reports) as one zip, since progress isn't synced between devices.
class ProgressBackup {
  ProgressBackup(this._db, this._now, {required this.tempDir});

  final ProgressDb _db;
  final DateTime Function() _now;
  final Future<Directory> Function() tempDir;

  /// Dates as ISO-8601 text, so time zones survive the round trip.
  static const _json = ValueSerializer.defaults(serializeDateTimeValuesAsString: true);

  static const _notBackup = 'This file is not a Lectrical Learn progress backup';
  static const _newer = 'This backup is from a newer version of the app';
  static const _damaged = 'This backup is damaged';

  /// Writes `lectrical-progress-yyyyMMdd-HHmm.zip` holding `progress.json`.
  Future<File> export() async {
    final data = {
      'schemaVersion': _db.schemaVersion,
      'exportedAt': _now().toUtc().toIso8601String(),
      'tables': {
        'sessions': [for (final r in await _db.select(_db.sessions).get()) r.toJson(serializer: _json)],
        'sessionItems': [for (final r in await _db.select(_db.sessionItems).get()) r.toJson(serializer: _json)],
        'bookmarks': [for (final r in await _db.select(_db.bookmarks).get()) r.toJson(serializer: _json)],
        'reports': [for (final r in await _db.select(_db.reports).get()) r.toJson(serializer: _json)],
      },
    };
    final bytes = utf8.encode(jsonEncode(data));
    final archive = Archive()..addFile(ArchiveFile('progress.json', bytes.length, bytes));
    final t = _now();
    String two(int v) => v.toString().padLeft(2, '0');
    final name = 'lectrical-progress-${t.year}${two(t.month)}${two(t.day)}-${two(t.hour)}${two(t.minute)}.zip';
    final file = File(p.join((await tempDir()).path, name));
    await file.writeAsBytes(ZipEncoder().encode(archive));
    return file;
  }

  /// Replaces all progress on this device with the backup in [zip]. The
  /// whole file is checked first; if anything is wrong nothing changes.
  Future<void> import(File zip) async {
    final Map<String, Object?> data;
    try {
      final archive = ZipDecoder().decodeBytes(await zip.readAsBytes());
      final entry = archive.findFile('progress.json');
      if (entry == null) throw const BackupFormatException(_notBackup);
      data = jsonDecode(utf8.decode(entry.content)) as Map<String, Object?>;
    } on BackupFormatException {
      rethrow;
    } catch (_) {
      throw const BackupFormatException(_notBackup);
    }

    final version = data['schemaVersion'];
    if (version is! int) throw const BackupFormatException(_notBackup);
    if (version > _db.schemaVersion) throw const BackupFormatException(_newer);

    final List<Session> sessions;
    final List<SessionItem> items;
    final List<Bookmark> bookmarks;
    final List<Report> reports;
    try {
      final tables = data['tables'] as Map<String, Object?>;
      List<Map<String, Object?>> rows(String name) => (tables[name] as List).cast<Map<String, Object?>>();
      sessions = [for (final r in rows('sessions')) Session.fromJson(r, serializer: _json)];
      items = [for (final r in rows('sessionItems')) SessionItem.fromJson(r, serializer: _json)];
      bookmarks = [for (final r in rows('bookmarks')) Bookmark.fromJson(r, serializer: _json)];
      reports = [for (final r in rows('reports')) Report.fromJson(r, serializer: _json)];
    } catch (_) {
      throw const BackupFormatException(_damaged);
    }

    await _db.transaction(() async {
      await _db.delete(_db.sessionItems).go();
      await _db.delete(_db.sessions).go();
      await _db.delete(_db.bookmarks).go();
      await _db.delete(_db.reports).go();
      await _db.batch((b) {
        b.insertAll(_db.sessions, sessions);
        b.insertAll(_db.sessionItems, items);
        b.insertAll(_db.bookmarks, bookmarks);
        b.insertAll(_db.reports, reports);
      });
    });
  }
}
