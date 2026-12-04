import 'package:bank_format/bank_format.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  test('spec example bank parses without issues', () async {
    final r = await loadBank(MemorySource(fixtureFiles()), bankFolder);
    expect(r.issues, isEmpty);
    expect(r.isValid, isTrue);
    final bank = r.bank!;
    expect(bank.meta.id, 'bs7671');
    expect(bank.meta.title, 'BS 7671 Wiring Regulations');
    expect(bank.meta.colour, '#F5A623');
    expect(bank.meta.icon, 'menu_book');
    expect(bank.meta.authors, ['lectrical']);
    expect(bank.meta.licence, 'CC-BY-4.0');
    expect(bank.folder, bankFolder);
    expect(bank.allQuestions.length, 4);
  });

  test('answers parse from both plain and {text, correct} forms', () async {
    final bank = (await loadBank(MemorySource(fixtureFiles()), bankFolder)).bank!;
    final q = bank.questionById('q-7f3a2c9e')!;
    expect(q.answers.map((a) => a.text), ['0.2 s', '0.4 s', '1 s', '5 s']);
    expect(q.answers.map((a) => a.correct), [false, true, false, false]);
    expect(q.correctAnswer.text, '0.4 s');
    expect(q.sectionId, 'part-4-ads');
    expect(q.image, 'images/table-41-1.png');
    expect(q.hint, 'Look at Table 41.1.');
    expect(q.explanation, startsWith('Table 41.1 sets **0.4 s**'));
    expect(q.explanation!.endsWith('\n'), isFalse);
    expect(q.reference, 'Reg 411.3.2.2, Table 41.1');
    expect(q.difficulty, 2);
    expect(q.tags, ['ads', 'earthing']);
    expect(q.keepOrder, isFalse);
    expect(bank.questionById('q-1b2c3d4e')!.keepOrder, isTrue);
  });

  test('further learning links parse in order, and are empty when left out', () async {
    final bank = (await loadBank(MemorySource(fixtureFiles()), bankFolder)).bank!;
    expect(bank.questionById('q-7f3a2c9e')!.further, const [
      FurtherLink(type: 'video', title: 'Disconnection times explained', url: 'https://www.youtube.com/watch?v=abc123'),
      FurtherLink(
        type: 'website',
        title: 'Automatic disconnection in practice',
        url: 'https://electrical.theiet.org/wiring-matters/',
      ),
    ]);
    expect(bank.questionById('q-1b2c3d4e')!.further, isEmpty);
  });

  test('further learning that is not a list of links is reported', () async {
    const base = 'id: q-cc33dd44\n    question: Q?\n    answers:\n      - a\n      - {text: b, correct: true}\n';
    final notList = await loadBank(withQuestion('${base}    further: https://a.com\n'), bankFolder);
    expect(notList.issues.map((i) => i.message), contains('Further learning must be a list of links'));
    final notMap = await loadBank(withQuestion('${base}    further:\n      - https://a.com\n'), bankFolder);
    expect(notMap.issues.map((i) => i.message), contains('Further learning must be a list of links'));
  });

  test('section tree, descendants and flat order', () async {
    final bank = (await loadBank(MemorySource(fixtureFiles()), bankFolder)).bank!;
    expect(bank.sectionAndDescendants('part-4'), {'part-4', 'part-4-ads'});
    expect(bank.sectionAndDescendants('part-6'), {'part-6'});
    expect(bank.flatSections.map((s) => s.id), ['part-4', 'part-4-ads', 'part-6']);
    expect(bank.sectionById('part-4-ads')!.title, 'Automatic disconnection');
    expect(bank.questionsBySection['part-4-ads']!.length, 2);
  });

  test('tests.yaml parses', () async {
    final bank = (await loadBank(MemorySource(fixtureFiles()), bankFolder)).bank!;
    final t = bank.tests.single;
    expect(t.id, 'part-4-mock');
    expect(t.title, 'Part 4 mock paper');
    expect(t.timeLimitMinutes, 45);
    expect(t.passMarkPercent, 60);
    expect(t.sections.map((s) => '${s.sectionId}:${s.count}'), ['part-4-ads:10', 'part-4:15']);
  });

  test('missing tests.yaml means no tests', () async {
    final r = await loadBank(fixtureWith({'$bankFolder/tests.yaml': null}), bankFolder);
    expect(r.issues, isEmpty);
    expect(r.bank!.tests, isEmpty);
  });

  test('loadBanksRepo finds every bank', () async {
    final results = await loadBanksRepo(MemorySource(fixtureFiles()));
    expect(results.map((r) => r.folder), [bankFolder]);
  });

  test('yaml syntax error reports file and line', () async {
    const sectionPath = '$bankFolder/sections/part-6-inspection-testing.yaml';
    final src = fixtureWith({
      sectionPath: 'section: part-6\nquestions:\n  - id: q-cc33dd44\n     question: bad indent\n',
      'banks/other/bank.yaml': 'id: other\ntitle: Other bank\nsections: []\n',
    });
    final results = await loadBanksRepo(src);
    final broken = results.firstWhere((r) => r.folder == bankFolder);
    final issue = broken.issues.firstWhere((i) => i.message.startsWith('YAML error:'));
    expect(issue.file, sectionPath);
    expect(issue.line, isNotNull);
    expect(issue.toString(), startsWith('$sectionPath:${issue.line} — YAML error:'));
    final other = results.firstWhere((r) => r.folder == 'banks/other');
    expect(other.isValid, isTrue);
  });

  test('unparseable bank.yaml gives no bank', () async {
    final r = await loadBank(fixtureWith({'$bankFolder/bank.yaml': 'id: [oops\n'}), bankFolder);
    expect(r.bank, isNull);
    expect(r.issues.single.message, startsWith('YAML error:'));
    expect(r.issues.single.file, '$bankFolder/bank.yaml');
  });
}
