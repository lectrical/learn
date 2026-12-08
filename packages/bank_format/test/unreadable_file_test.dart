import 'package:bank_format/bank_format.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  test('I1: a section file that is not UTF-8 is reported, and other banks still load', () async {
    final files = fixtureFiles();
    // "Café £5" saved by Notepad in ANSI (Latin-1): not valid UTF-8.
    files['$bankFolder/sections/part-6-inspection-testing.yaml'] = [
      ...'section: part-6\nquestions:\n  - id: q-cc33dd44\n    question: Caf'.codeUnits,
      0xE9,
      ...' costs '.codeUnits,
      0xA3,
      ...'5?\n    answers: [a, {text: b, correct: true}]\n'.codeUnits,
    ];
    files['banks/other/bank.yaml'] = 'id: other\ntitle: Other bank\nsections: []\n'.codeUnits;
    final results = await loadBanksRepo(MemorySource(files));
    final broken = results.firstWhere((r) => r.folder == bankFolder);
    expect(
      broken.issues.map((i) => i.toString()),
      contains('$bankFolder/sections/part-6-inspection-testing.yaml — File is not UTF-8 text (save it as UTF-8)'),
    );
    expect(results.firstWhere((r) => r.folder == 'banks/other').isValid, isTrue);
  });

  test('I1: an unreadable bank.yaml gives that bank an issue instead of failing everything', () async {
    final files = fixtureFiles();
    files['$bankFolder/bank.yaml'] = [0xFF, 0xFE, 0x00];
    files['banks/other/bank.yaml'] = 'id: other\ntitle: Other bank\nsections: []\n'.codeUnits;
    final results = await loadBanksRepo(MemorySource(files));
    final broken = results.firstWhere((r) => r.folder == bankFolder);
    expect(broken.bank, isNull);
    expect(broken.issues.single.message, 'File is not UTF-8 text (save it as UTF-8)');
    expect(results.firstWhere((r) => r.folder == 'banks/other').isValid, isTrue);
  });
}
