import 'dart:convert';
import 'dart:io';

import 'package:bank_format/bank_format.dart';
import 'package:path/path.dart' as p;

const fixtureRoot = 'test/fixtures/good_repo';
const bankFolder = 'banks/bs7671';

/// All files of the good fixture repo, keyed by repo-relative `/` paths.
Map<String, List<int>> fixtureFiles() {
  final out = <String, List<int>>{};
  for (final f in Directory(fixtureRoot).listSync(recursive: true)) {
    if (f is File) {
      final rel = p.relative(f.path, from: fixtureRoot).replaceAll(r'\', '/');
      out[rel] = f.readAsBytesSync();
    }
  }
  return out;
}

/// The fixture with some files replaced (text) or removed (null).
MemorySource fixtureWith(Map<String, String?> changes) {
  final files = fixtureFiles();
  changes.forEach((path, text) {
    if (text == null) {
      files.remove(path);
    } else {
      files[path] = utf8.encode(text);
    }
  });
  return MemorySource(files);
}

/// The fixture with the part-6 section's questions replaced by one question,
/// given as a YAML map body indented by 4 spaces (without the leading "- ").
MemorySource withQuestion(String questionYaml) => fixtureWith({
      '$bankFolder/sections/part-6-inspection-testing.yaml':
          'section: part-6\nquestions:\n  - $questionYaml\n',
    });

Future<List<String>> messagesFor(BankFileSource src) async =>
    (await loadBank(src, bankFolder)).issues.map((i) => i.message).toList();
