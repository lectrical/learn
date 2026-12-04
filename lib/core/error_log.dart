import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'secrets.dart';

/// The screen on show, kept up to date by the app's router (see app.dart), so
/// an error can say where it happened.
String currentScreen = '';

/// One error the app didn't handle (or the same one, repeated).
class ErrorEntry {
  const ErrorEntry({
    required this.time,
    required this.message,
    required this.stack,
    required this.screen,
    required this.device,
    this.count = 1,
  });

  /// When it last happened.
  final DateTime time;
  final String message;

  /// Where in the code it happened.
  final String stack;
  final String screen;
  final String device;

  /// How many times it happened (repeats within a minute are counted here).
  final int count;

  ErrorEntry repeated(DateTime at) =>
      ErrorEntry(time: at, message: message, stack: stack, screen: screen, device: device, count: count + 1);

  Map<String, Object?> toJson() => {
    'time': time.toUtc().toIso8601String(),
    'message': message,
    'stack': stack,
    'screen': screen,
    'device': device,
    'count': count,
  };

  factory ErrorEntry.fromJson(Map<String, Object?> json) => ErrorEntry(
    time: DateTime.parse(json['time']! as String),
    message: json['message']! as String,
    stack: json['stack'] as String? ?? '',
    screen: json['screen'] as String? ?? '',
    device: json['device'] as String? ?? '',
    count: json['count'] as int? ?? 1,
  );
}

/// Errors the app didn't handle, kept on this device so the owner can read
/// them in Settings → Error log. Nothing is sent anywhere: the log only leaves
/// the device if the owner shares it.
///
/// Recording never throws, and a save that fails is dropped: the log must
/// never cause an error of its own.
class ErrorLog extends ChangeNotifier {
  ErrorLog({
    Future<File> Function()? file,
    DateTime Function()? now,
    this.device = '',
    this.saveGap = const Duration(seconds: 2),
  }) : _openFile = file,
       _now = now ?? DateTime.now;

  static const maxEntries = 50;
  static const maxStackLines = 40;
  static const maxMessageLength = 2000;
  static const repeatWindow = Duration(minutes: 1);

  final Future<File> Function()? _openFile;
  final DateTime Function() _now;
  final String device;

  /// During a run of errors, the least time between two saves.
  final Duration saveGap;

  List<ErrorEntry> _entries = [];
  DateTime? _seenAt;
  bool _recording = false;

  /// Nothing is saved until the saved log has been read, so an error during
  /// start-up can't save over it.
  bool _loaded = false;

  /// Newest first.
  List<ErrorEntry> get entries => List.unmodifiable(_entries);

  /// Errors since the log was last opened.
  int get newCount => _entries.where((e) => _seenAt == null || e.time.isAfter(_seenAt!)).length;

  /// Reads the saved log. A missing or damaged file gives an empty log. Errors
  /// recorded before this finished are kept, on top. Saving starts after this.
  Future<void> load() async {
    try {
      await _read();
    } finally {
      _loaded = true;
      if (_saveAgain) {
        _saveAgain = false;
        _save();
      }
    }
  }

  Future<void> _read() async {
    try {
      final file = await _openFile?.call();
      if (file == null || !file.existsSync()) return;
      final json = jsonDecode(await file.readAsString()) as Map<String, Object?>;
      final saved = [
        for (final e in json['entries']! as List<Object?>) ErrorEntry.fromJson(e! as Map<String, Object?>),
      ];
      final seen = json['seenAt'] as String?;
      _seenAt ??= seen == null ? null : DateTime.parse(seen);
      _entries = [..._entries, ...saved].take(maxEntries).toList();
      _changed(save: false);
    } catch (_) {
      // A damaged log is not worth an error: start afresh.
    }
  }

  /// Records [error]. Never throws.
  void record(Object error, StackTrace? stack, {String screen = ''}) {
    // An error raised while recording one is dropped, so the log can't feed itself.
    if (_recording) return;
    _recording = true;
    try {
      final now = _now();
      final message = _cut(redactSecrets('$error'), maxMessageLength);
      final lines = redactSecrets(stack?.toString() ?? '').trimRight().split('\n');
      final trace = lines.take(maxStackLines).join('\n');
      final where = screen.isNotEmpty ? screen : currentScreen;
      final i = _entries.indexWhere(
        (e) =>
            e.message == message && e.stack.split('\n').first == lines.first && now.difference(e.time) <= repeatWindow,
      );
      if (i >= 0) {
        final again = _entries.removeAt(i).repeated(now);
        _entries.insert(0, again);
      } else {
        _entries.insert(0, ErrorEntry(time: now, message: message, stack: trace, screen: where, device: device));
        if (_entries.length > maxEntries) _entries.removeRange(maxEntries, _entries.length);
      }
      _changed();
    } catch (_) {
      // Nothing to do: recording must never throw.
    } finally {
      _recording = false;
    }
  }

  /// Marks every error so far as seen.
  Future<void> markSeen() async {
    _seenAt = _now();
    _changed();
    await saved();
  }

  Future<void> clear() async {
    _entries = [];
    _seenAt = _now();
    _changed();
    await saved();
  }

  /// The whole log as plain text, for sharing.
  String asText() {
    final out = StringBuffer('Lectrical Learn error log\n\n');
    for (final e in _entries) {
      out
        ..writeln(
          '${e.time.toUtc().toIso8601String()} · ${e.screen.isEmpty ? 'unknown screen' : e.screen}'
          ' · ${e.device}${e.count > 1 ? ' · ${e.count} times' : ''}',
        )
        ..writeln(e.message)
        ..writeln(e.stack)
        ..writeln();
    }
    return out.toString();
  }

  /// Completes once every change so far is saved (or has failed to save).
  Future<void> saved() async {
    while (_saving != null) {
      await _saving;
    }
  }

  // Saving: one at a time. Changes made meanwhile are saved once, afterwards.
  Future<void>? _saving;
  bool _saveAgain = false;

  void _changed({bool save = true}) {
    if (save) _save();
    // Told later, not now: an error can arrive in the middle of building a
    // screen, when the screen can't be asked to rebuild.
    // A listener that throws is reported (through FlutterError) back to
    // record: the guard drops it, or each report would set off the next.
    scheduleMicrotask(() {
      _recording = true;
      try {
        notifyListeners();
      } catch (_) {
      } finally {
        _recording = false;
      }
    });
  }

  void _save() {
    if (_openFile == null) return;
    if (_saving != null || !_loaded) {
      _saveAgain = true;
      return;
    }
    _saving = _write()
        .then((_) async {
          // More errors came in while saving: wait a little before the next save.
          if (_saveAgain) await Future<void>.delayed(saveGap);
        })
        .whenComplete(() {
          _saving = null;
          if (_saveAgain) {
            _saveAgain = false;
            _save();
          }
        });
  }

  Future<void> _write() async {
    try {
      final file = await _openFile!();
      final json = {
        'seenAt': _seenAt?.toUtc().toIso8601String(),
        'entries': [for (final e in _entries) e.toJson()],
      };
      // Into a temporary file first, then renamed over the log in one step: if
      // the app is closed part-way, the last whole save is still there.
      final temp = File('${file.path}.tmp');
      await temp.writeAsString(jsonEncode(json), flush: true);
      await temp.rename(file.path);
    } catch (_) {
      // A full disk or a missing folder: the log stays in memory.
    }
  }

  static String _cut(String text, int max) => text.length <= max ? text : text.substring(0, max);
}

/// Sends every error the app doesn't handle to [log]: errors inside Flutter
/// (building and drawing screens) and everything else. Flutter's own handling
/// still runs, so errors still show in the console while developing.
void catchErrors(ErrorLog log) {
  final flutterBefore = FlutterError.onError;
  FlutterError.onError = (details) {
    log.record(details.exception, details.stack);
    flutterBefore?.call(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    log.record(error, stack);
    return false;
  };
}

/// Keeps [currentScreen] up to date as [router] moves between screens.
/// Returns a function that stops it.
VoidCallback trackScreen(GoRouter router) {
  // The delegate's state, not currentConfiguration.uri: that leaves out
  // pages opened with push.
  void note() {
    try {
      currentScreen = router.routerDelegate.state.uri.path;
    } catch (_) {}
  }

  router.routerDelegate.addListener(note);
  return () => router.routerDelegate.removeListener(note);
}

/// The app's error log. main.dart overrides this with one saved to a file.
final errorLogProvider = Provider<ErrorLog>((_) => ErrorLog());
