import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// Read-only access to a banks repo, wherever it lives (a folder on disk,
/// or files unpacked from a zip). Paths are repo-relative and use `/`.
abstract class BankFileSource {
  /// The file's text, or null if it doesn't exist. Throws [FormatException]
  /// if it isn't valid UTF-8, and [FileSystemException] if it can't be read.
  Future<String?> readText(String path);

  /// The file's size in bytes, or null if it doesn't exist.
  Future<int?> sizeOf(String path);

  /// Every file path under [dir] (recursively), sorted.
  Future<List<String>> listFiles(String dir);

  /// The file's bytes, or null if it doesn't exist.
  Future<List<int>?> readBytes(String path);
}

/// A banks repo in a folder on disk.
class DirectorySource implements BankFileSource {
  DirectorySource(this.rootPath);

  final String rootPath;

  File _file(String path) => File(p.joinAll([rootPath, ...path.split('/')]));

  @override
  Future<String?> readText(String path) async {
    final f = _file(path);
    return await f.exists() ? utf8.decode(await f.readAsBytes()) : null;
  }

  @override
  Future<List<int>?> readBytes(String path) async {
    final f = _file(path);
    return await f.exists() ? f.readAsBytes() : null;
  }

  @override
  Future<int?> sizeOf(String path) async {
    final f = _file(path);
    return await f.exists() ? f.length() : null;
  }

  @override
  Future<List<String>> listFiles(String dir) async {
    final d = Directory(p.joinAll([rootPath, ...dir.split('/')]));
    if (!await d.exists()) return [];
    final out = <String>[];
    await for (final e in d.list(recursive: true, followLinks: false)) {
      if (e is File) {
        out.add(p.relative(e.path, from: rootPath).replaceAll(r'\', '/'));
      }
    }
    out.sort();
    return out;
  }
}

/// A banks repo held in memory, e.g. unpacked from a downloaded zip.
class MemorySource implements BankFileSource {
  MemorySource(this.files);

  /// File bytes keyed by repo-relative `/` path.
  final Map<String, List<int>> files;

  @override
  Future<String?> readText(String path) async {
    final b = files[path];
    return b == null ? null : utf8.decode(b);
  }

  @override
  Future<List<int>?> readBytes(String path) async => files[path];

  @override
  Future<int?> sizeOf(String path) async => files[path]?.length;

  @override
  Future<List<String>> listFiles(String dir) async {
    final prefix = dir.isEmpty || dir.endsWith('/') ? dir : '$dir/';
    return files.keys.where((k) => k.startsWith(prefix)).toList()..sort();
  }
}
