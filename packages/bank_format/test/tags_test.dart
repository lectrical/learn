import 'package:bank_format/bank_format.dart';
import 'package:test/test.dart';

import 'helpers.dart';

/// The fixture with [lists] added to bank.yaml, the other sections' questions
/// removed, and one question carrying [questionExtra].
MemorySource bankWith(String lists, {String questionExtra = ''}) => fixtureWith({
  '$bankFolder/bank.yaml':
      'id: bs7671\ntitle: T\n${lists}sections:\n  - id: part-6\n    title: Six\n    file: sections/part-6-inspection-testing.yaml\n',
  '$bankFolder/tests.yaml': null,
  '$bankFolder/sections/part-6-inspection-testing.yaml':
      'section: part-6\nquestions:\n  - id: q-00000001\n    question: Q\n    answers:\n'
      '      - text: a\n        correct: true\n      - b\n$questionExtra',
});

const lists = '''
topics:
  - id: earthing-and-bonding
    title: Earthing and bonding
    children:
      - id: bonding
        title: Bonding
  - id: fire
    title: Fire
skills:
  - id: tables
    title: Tables
''';

Future<LoadResult> load(MemorySource src) => loadBank(src, bankFolder);

void main() {
  test('reads topics, skills and labels', () async {
    final r = await load(bankWith(lists, questionExtra: '    tags: [bonding, tables]\n    labels: [paper-q16]\n'));
    expect(r.issues, isEmpty);
    final bank = r.bank!;
    expect(bank.topics.map((t) => t.id), ['earthing-and-bonding', 'fire']);
    expect(bank.topics.first.children.single.title, 'Bonding');
    expect(bank.skills.single.id, 'tables');
    expect(bank.hasTagLists, isTrue);
    expect(bank.tagById('bonding')!.title, 'Bonding');
    expect(bank.tagById('tables')!.title, 'Tables');
    expect(bank.tagById('nope'), isNull);
    final q = bank.allQuestions.single;
    expect(q.tags, ['bonding', 'tables']);
    expect(q.labels, ['paper-q16']);
  });

  test('a tag not in the lists is an error', () async {
    final r = await load(bankWith(lists, questionExtra: '    tags: [earthling]\n'));
    final issue = r.issues.single;
    expect(issue.message, 'Unknown tag: earthling');
    expect(issue.file, '$bankFolder/sections/part-6-inspection-testing.yaml');
    expect(issue.line, 9);
  });

  test('a topic with smaller topics cannot be used', () async {
    expect(await messagesFor(bankWith(lists, questionExtra: '    tags: [earthing-and-bonding]\n')), [
      'Tag "earthing-and-bonding" has smaller topics: use one of those',
    ]);
  });

  test('a topic with no smaller topics can be used', () async {
    expect(await messagesFor(bankWith(lists, questionExtra: '    tags: [fire]\n')), isEmpty);
  });

  test('ids are unique across topics and skills', () async {
    expect(
      await messagesFor(bankWith('topics:\n  - id: tables\n    title: A\nskills:\n  - id: tables\n    title: B\n')),
      ['Duplicate tag id: tables'],
    );
  });

  test('ids are kebab', () async {
    expect(await messagesFor(bankWith('skills:\n  - id: Tables\n    title: B\n')), [
      'Tag id must be lowercase-kebab: Tables',
    ]);
  });

  test('a missing or blank title, or a missing id, is an error', () async {
    expect(await messagesFor(bankWith('skills:\n  - id: tables\n')), ['Missing field: title']);
    expect(await messagesFor(bankWith('skills:\n  - id: tables\n    title: "  "\n')), ['Missing field: title']);
    expect(await messagesFor(bankWith('skills:\n  - title: Tables\n')), ['Missing field: id']);
    expect(await messagesFor(bankWith('skills:\n  - tables\n')), ['Missing field: id']);
  });

  test('a list that is not a list is an error', () async {
    expect(await messagesFor(bankWith('topics: bonding\n')), ['Missing field: topics must be a list']);
  });

  test('topics nest only once', () async {
    expect(
      await messagesFor(
        bankWith('''
topics:
  - id: a
    title: A
    children:
      - id: x
        title: X
        children:
          - id: y
            title: Y
'''),
      ),
      ['Topics can only have one level of smaller topics: x'],
    );
  });

  test('skills cannot have children', () async {
    expect(
      await messagesFor(
        bankWith('skills:\n  - id: tables\n    title: T\n    children:\n      - id: x\n        title: X\n'),
      ),
      ["Skills can't have smaller skills: tables"],
    );
  });

  test('a bank with no lists does not check tags', () async {
    final r = await load(bankWith('', questionExtra: '    tags: [anything, at-all]\n'));
    expect(r.issues, isEmpty);
    expect(r.bank!.hasTagLists, isFalse);
  });

  test('a bank with only skills checks tags', () async {
    expect(await messagesFor(bankWith('skills:\n  - id: tables\n    title: T\n', questionExtra: '    tags: [x]\n')), [
      'Unknown tag: x',
    ]);
  });

  test('write then read gives the same topics, skills and labels', () async {
    final bank = (await load(
      bankWith(lists, questionExtra: '    tags: [bonding, tables]\n    labels: [paper-q16, "check, me"]\n'),
    )).bank!;
    final yaml = writeBankYaml(bank.meta, bank.sections, topics: bank.topics, skills: bank.skills);
    final section = writeSectionYaml('part-6', bank.allQuestions.toList());
    final back = await load(
      fixtureWith({
        '$bankFolder/bank.yaml': yaml,
        '$bankFolder/tests.yaml': null,
        '$bankFolder/sections/part-6-inspection-testing.yaml': section,
      }),
    );
    expect(back.issues, isEmpty);
    expect(back.bank!.topics, bank.topics);
    expect(back.bank!.skills, bank.skills);
    expect(back.bank!.allQuestions, bank.allQuestions);
    expect(yaml.indexOf('topics:'), lessThan(yaml.indexOf('skills:')));
    expect(yaml.indexOf('skills:'), lessThan(yaml.indexOf('sections:')));
  });

  test('a bank with no lists writes no topics or skills lines', () async {
    final bank = (await load(bankWith(''))).bank!;
    final yaml = writeBankYaml(bank.meta, bank.sections);
    expect(yaml, isNot(contains('topics')));
    expect(yaml, isNot(contains('skills')));
    expect(writeSectionYaml('part-6', bank.allQuestions.toList()), isNot(contains('labels')));
  });

  test('labels are part of a question', () {
    const q = Question(id: 'q-1', sectionId: 's', question: 'Q', answers: []);
    expect(q.copyWith(labels: ['x']), isNot(q));
    expect(q.copyWith(labels: ['x']).labels, ['x']);
    expect(q.copyWith(labels: ['x']).copyWith(tags: ['t']).labels, ['x']);
  });
}
