import 'dart:io';

import 'package:archive/archive.dart';
import 'package:bank_format/bank_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('starter bank zip loads with no issues', () async {
    final zip = ZipDecoder().decodeBytes(File('assets/starter_banks.zip').readAsBytesSync());
    final files = <String, List<int>>{
      for (final f in zip.files)
        if (f.isFile) f.name: f.content,
    };
    expect(files.keys, everyElement(startsWith('banks/')));
    final results = await loadBanksRepo(MemorySource(files));
    expect(results, isNotEmpty);
    for (final r in results) {
      expect(r.issues, isEmpty, reason: r.issues.join('\n'));
    }
    expect(results.first.bank!.meta.id, 'sample-electrical');
  });
}
