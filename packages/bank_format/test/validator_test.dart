import 'dart:convert';

import 'package:bank_format/bank_format.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  const good = 'id: q-cc33dd44\n    question: Q?\n    answers:\n      - a\n      - {text: b, correct: true}\n';

  test('a good question has no issues', () async {
    expect(await messagesFor(withQuestion(good)), isEmpty);
  });

  group('further learning links', () {
    Question withLinks(List<FurtherLink> links) => Question(
      id: 'q-cc33dd44',
      sectionId: 's',
      question: 'Q?',
      answers: const [
        Answer(text: 'a'),
        Answer(text: 'b', correct: true),
      ],
      further: links,
    );
    const ok = FurtherLink(type: 'video', title: 'Watch', url: 'https://www.youtube.com/watch?v=x');

    test('good links have no problems', () {
      const read = FurtherLink(type: 'website', title: 'Read', url: 'https://a.com/b');
      expect(questionProblems(withLinks([ok, read])), isEmpty);
    });

    test('an unknown type', () {
      expect(questionProblems(withLinks([ok, const FurtherLink(type: 'film', title: 'T', url: 'https://a.com')])), [
        'Link 2: unknown type "film" (video or website)',
      ]);
    });

    test('an empty title', () {
      expect(questionProblems(withLinks([const FurtherLink(type: 'video', title: ' ', url: 'https://a.com')])), [
        'Link 1: title is empty',
      ]);
    });

    test('an empty address', () {
      expect(questionProblems(withLinks([const FurtherLink(type: 'video', title: 'T', url: '')])), [
        'Link 1: address is empty',
      ]);
    });

    test('an unsafe address', () {
      expect(questionProblems(withLinks([const FurtherLink(type: 'video', title: 'T', url: 'http://a.com')])), [
        'Link 1: address must start with https:// and have no user name or password',
      ]);
    });

    test('isSafeLink allows only plain https addresses', () {
      expect(isSafeLink('https://www.youtube.com/watch?v=x'), isTrue);
      for (final bad in [
        'http://a.com',
        'javascript:alert(1)',
        'https://user:pass@a.com',
        'https://user@a.com',
        'https://',
        'file:///c:/x',
        'intent://a.com#Intent;end',
        'HTTPS://',
        '',
      ]) {
        expect(isSafeLink(bad), isFalse, reason: bad);
      }
    });
  });

  test('missing bank title', () async {
    final src = fixtureWith({'$bankFolder/bank.yaml': 'id: bs7671\nsections: []\n'});
    expect(await messagesFor(src), contains('Missing field: title'));
  });

  test('bank id must be kebab', () async {
    final src = fixtureWith({'$bankFolder/bank.yaml': 'id: BS_7671\ntitle: T\nsections: []\n'});
    expect(await messagesFor(src), contains('Bank id must be lowercase-kebab: BS_7671'));
  });

  test('section id must be kebab', () async {
    final src = fixtureWith({
      '$bankFolder/bank.yaml': 'id: bs7671\ntitle: T\nsections:\n  - id: Part 4\n    title: P\n',
    });
    expect(await messagesFor(src), contains('Section id must be lowercase-kebab: Part 4'));
  });

  test('duplicate section id', () async {
    final src = fixtureWith({
      '$bankFolder/bank.yaml': 'id: bs7671\ntitle: T\nsections:\n  - id: a\n    title: A\n  - id: a\n    title: B\n',
    });
    expect(await messagesFor(src), contains('Duplicate section id: a'));
  });

  test('section file not found', () async {
    final src = fixtureWith({'$bankFolder/sections/part-6-inspection-testing.yaml': null});
    expect(await messagesFor(src), contains('Section file not found: sections/part-6-inspection-testing.yaml'));
  });

  test('section file id mismatch', () async {
    final src = fixtureWith({
      '$bankFolder/sections/part-6-inspection-testing.yaml': 'section: part-7\nquestions: []\n',
    });
    expect(await messagesFor(src), contains('Section file says "part-7" but bank.yaml expects "part-6"'));
  });

  test('question without id', () async {
    expect(
      await messagesFor(withQuestion('question: Q?\n    answers: [a, {text: b, correct: true}]\n')),
      contains('Question has no id (run with --fix-ids)'),
    );
  });

  test('invalid question id', () async {
    expect(await messagesFor(withQuestion(good.replaceFirst('q-cc33dd44', 'Q1'))), contains('Invalid question id: Q1'));
  });

  test('duplicate question id across files', () async {
    expect(
      await messagesFor(withQuestion(good.replaceFirst('q-cc33dd44', 'q-aa11bb22'))),
      contains('Duplicate question id q-aa11bb22 (also in $bankFolder/sections/part-4-protection.yaml)'),
    );
  });

  test('empty question text', () async {
    expect(await messagesFor(withQuestion(good.replaceFirst('Q?', '"  "'))), contains('Question text is empty'));
  });

  test('fewer than 2 answers', () async {
    expect(
      await messagesFor(
        withQuestion('id: q-cc33dd44\n    question: Q?\n    answers:\n      - {text: b, correct: true}\n'),
      ),
      contains('Needs at least 2 answers'),
    );
  });

  test('more than 6 answers', () async {
    expect(
      await messagesFor(
        withQuestion('id: q-cc33dd44\n    question: Q?\n    answers: [a, b, c, d, e, f, {text: g, correct: true}]\n'),
      ),
      contains('No more than 6 answers'),
    );
  });

  test('empty answer', () async {
    expect(
      await messagesFor(
        withQuestion('id: q-cc33dd44\n    question: Q?\n    answers: ["", {text: b, correct: true}]\n'),
      ),
      contains('An answer is empty'),
    );
  });

  test('two correct answers rejected', () async {
    expect(
      await messagesFor(
        withQuestion(
          'id: q-cc33dd44\n    question: Q?\n    answers:\n      - {text: a, correct: true}\n      - {text: b, correct: true}\n',
        ),
      ),
      contains('Needs exactly one correct answer (found 2)'),
    );
  });

  test('no correct answer rejected', () async {
    expect(
      await messagesFor(withQuestion('id: q-cc33dd44\n    question: Q?\n    answers: [a, b]\n')),
      contains('Needs exactly one correct answer (found 0)'),
    );
  });

  test('difficulty out of range', () async {
    expect(await messagesFor(withQuestion('$good    difficulty: 4\n')), contains('Difficulty must be 1, 2 or 3'));
  });

  test('image not found', () async {
    expect(
      await messagesFor(withQuestion('$good    image: images/nope.png\n')),
      contains('Image not found: images/nope.png'),
    );
  });

  test('image wrong type', () async {
    expect(
      await messagesFor(withQuestion('$good    image: images/x.gif\n')),
      contains('Image must be PNG, JPG or WebP: images/x.gif'),
    );
  });

  test('image over 1 MB', () async {
    final files = fixtureFiles();
    files['$bankFolder/images/big.jpg'] = List.filled(1024 * 1024 + 1, 0);
    files['$bankFolder/sections/part-6-inspection-testing.yaml'] = utf8.encode(
      'section: part-6\nquestions:\n  - $good    image: images/big.jpg\n',
    );
    expect(await messagesFor(MemorySource(files)), contains('Image is over 1 MB: images/big.jpg'));
  });

  test('test template rules', () async {
    final src = fixtureWith({
      '$bankFolder/tests.yaml':
          'tests:\n  - id: t1\n    title: T\n    time_limit_minutes: 0\n    pass_mark_percent: 101\n'
          '    sections:\n      - section: nowhere\n        count: 0\n',
    });
    final m = await messagesFor(src);
    expect(m, contains('Test "t1": unknown section "nowhere"'));
    expect(m, contains('Test "t1": count must be at least 1'));
    expect(m, contains('Test "t1": time limit must be 1–600 minutes'));
    expect(m, contains('Test "t1": pass mark must be 1–100%'));
  });

  test('questionProblems checks a single question without files', () {
    const q = Question(
      id: 'q-00000000',
      sectionId: 'part-6',
      question: 'Q?',
      answers: [
        Answer(text: 'a', correct: true),
        Answer(text: 'b', correct: true),
      ],
    );
    expect(questionProblems(q), ['Needs exactly one correct answer (found 2)']);
  });

  test('validateBank returns the load issues', () async {
    final issues = await validateBank(
      withQuestion('id: q-cc33dd44\n    question: Q?\n    answers: [a, b]\n'),
      bankFolder,
    );
    expect(issues.map((i) => i.message), contains('Needs exactly one correct answer (found 0)'));
  });
}
