import 'package:bank_format/bank_format.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  test('hash is stable for the same files', () async {
    final a = await bankContentHash(MemorySource(fixtureFiles()), bankFolder);
    final b = await bankContentHash(MemorySource(fixtureFiles()), bankFolder);
    expect(a, b);
    expect(a, matches(RegExp(r'^[0-9a-f]{64}$')));
  });

  test('hash changes when an image changes', () async {
    final files = fixtureFiles();
    final before = await bankContentHash(MemorySource(files), bankFolder);
    files['$bankFolder/images/table-41-1.png'] = [...files['$bankFolder/images/table-41-1.png']!, 0];
    expect(await bankContentHash(MemorySource(files), bankFolder), isNot(before));
  });

  test('hash ignores files outside the bank', () async {
    final files = fixtureFiles();
    final before = await bankContentHash(MemorySource(files), bankFolder);
    files['README.md'] = [1, 2, 3];
    files['banks/other/bank.yaml'] = [4, 5, 6];
    files['banks/bs7671-extra/bank.yaml'] = [7];
    expect(await bankContentHash(MemorySource(files), bankFolder), before);
  });
}
