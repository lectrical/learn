import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'source.dart';

/// A SHA-256 of every file in the bank at [folder], so a device can tell
/// whether a bank actually changed between two downloads.
Future<String> bankContentHash(BankFileSource repo, String folder) async {
  final paths = await repo.listFiles(folder);
  final bytes = <int>[];
  for (final path in paths) {
    bytes
      ..addAll(utf8.encode('$path\n'))
      ..addAll(await repo.readBytes(path) ?? const [])
      ..add(0x0A);
  }
  return sha256.convert(bytes).toString();
}
