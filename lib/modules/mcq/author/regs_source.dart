import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:reference_books/reference_books.dart';

import '../../../core/settings.dart';

/// Reads a `.regs` folder (from `index_book`) into question targets, with appendix tables' text
/// from the `.checked` folder beside it. Null when [path] is unset or not there. Read only:
/// nothing from it is written anywhere or sent anywhere.
Future<List<Target>?> readRegsFolder(String path) async {
  if (path.trim().isEmpty) return null;
  final dir = Directory(path);
  if (!await dir.exists()) return null;
  final files = {
    await for (final f in dir.list())
      if (f is File && (f.path.endsWith('.md') || f.path.endsWith('.json'))) p.basename(f.path): await f.readAsString(),
  };
  final checked = path.endsWith('.regs') ? '${path.substring(0, path.length - '.regs'.length)}.checked' : '';
  return findTargets(files, pages: checked.isEmpty ? const {} : readCopy(checked, extension: '.md'));
}

/// The checked regulations from the folder chosen in Settings → Publishing.
final regsTargetsProvider = FutureProvider<List<Target>?>(
  (ref) => readRegsFolder(ref.watch(settingsProvider).regsPath),
);
