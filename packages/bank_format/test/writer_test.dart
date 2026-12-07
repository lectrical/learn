import 'dart:convert';
import 'dart:math';

import 'package:bank_format/bank_format.dart';
import 'package:test/test.dart';

import 'helpers.dart';

Future<Bank> fixtureBank() async => (await loadBank(MemorySource(fixtureFiles()), bankFolder)).bank!;

/// Writes [questions] as the part-6 section file and loads them back.
Future<List<Question>> roundTripSection(List<Question> questions) async {
  final yaml = writeSectionYaml('part-6', questions);
  final r = await loadBank(fixtureWith({'$bankFolder/sections/part-6-inspection-testing.yaml': yaml}), bankFolder);
  return r.bank!.questionsBySection['part-6']!;
}

void main() {
  test('round trip: every fixture question survives write then parse', () async {
    final bank = await fixtureBank();
    for (final q in bank.allQuestions) {
      final back = await roundTripSection([q.copyWith(sectionId: 'part-6')]);
      expect(back.single, q.copyWith(sectionId: 'part-6'));
    }
  });

  test('writer is stable', () async {
    final bank = await fixtureBank();
    final qs = bank.questionsBySection['part-4-ads']!;
    final once = writeSectionYaml('part-4-ads', qs);
    final r = await loadBank(fixtureWith({'$bankFolder/sections/part-4-ads.yaml': once}), bankFolder);
    final twice = writeSectionYaml('part-4-ads', r.bank!.questionsBySection['part-4-ads']!);
    expect(twice, once);
  });

  test('wrong answers are plain strings and the correct one is text/correct', () async {
    final bank = await fixtureBank();
    final yaml = writeSectionYaml('part-4-ads', [bank.questionById('q-7f3a2c9e')!]);
    expect(yaml, contains('      - 0.2 s\n      - text: 0.4 s\n        correct: true\n      - 1 s\n'));
    // One line of text is written inline; only multi-line text uses a `|` block.
    expect(yaml, contains('    explanation: Table 41.1 sets **0.4 s**'));
    expect(yaml, isNot(contains('keep_order')));
    expect(yaml.endsWith('\n'), isTrue);
  });

  test('further learning links are written after the reference', () async {
    final bank = await fixtureBank();
    final yaml = writeSectionYaml('part-4-ads', [bank.questionById('q-7f3a2c9e')!]);
    expect(
      yaml,
      contains(
        '    reference: Reg 411.3.2.2, Table 41.1\n'
        '    further:\n'
        '      - type: video\n'
        '        title: Disconnection times explained\n'
        '        url: https://www.youtube.com/watch?v=abc123\n'
        '      - type: website\n',
      ),
    );
    expect(yaml.indexOf('further:'), lessThan(yaml.indexOf('difficulty:')));
  });

  test('quotes risky strings', () async {
    const risky = [
      'yes',
      '0.4',
      '12',
      '1e5',
      '2026-01-01',
      '1:30',
      '- 5',
      'a: b',
      '#3',
      'null',
      ' padded ',
      'say "hi"',
      'x #y',
      '[1]',
      'true',
      '@me',
      '',
    ];
    final q = Question(
      id: 'q-0000aaaa',
      sectionId: 'part-6',
      question: 'Which?',
      answers: [
        const Answer(text: 'right', correct: true),
        for (final r in risky.where((r) => r.isNotEmpty).take(9)) Answer(text: r),
      ],
      hint: risky[9],
      reference: risky[10],
      explanation: risky[11],
      tags: [risky[12], risky[13], risky[14], risky[15], '0.4 s'],
    );
    final back = await roundTripSection([q]);
    expect(back.single, q);
  });

  test('multi-line question text round-trips', () async {
    const q = Question(
      id: 'q-0000bbbb',
      sectionId: 'part-6',
      question: 'Line one\nLine two',
      answers: [
        Answer(text: 'a', correct: true),
        Answer(text: 'b'),
      ],
    );
    expect((await roundTripSection([q])).single, q);
  });

  test('bank.yaml round trip', () async {
    final bank = await fixtureBank();
    final yaml = writeBankYaml(bank.meta, bank.sections);
    final back = (await loadBank(fixtureWith({'$bankFolder/bank.yaml': yaml}), bankFolder)).bank!;
    expect(back.meta, bank.meta);
    expect(back.sections, bank.sections);
  });

  test('writes a topic weight only when it is not 3', () {
    const meta = BankMeta(id: 'b', title: 'B');
    final yaml = writeBankYaml(
      meta,
      const [],
      topics: const [
        TagDef(id: 'rcds', title: 'RCDs', weight: 5),
        TagDef(id: 'middling', title: 'Middling', weight: 3),
        TagDef(id: 'plain', title: 'Plain'),
      ],
    );
    expect(yaml, contains('  - id: rcds\n    title: RCDs\n    weight: 5\n'));
    expect(yaml, contains('  - id: middling\n    title: Middling\n  - id: plain\n'));
  });

  test('a smaller topic keeps a weight of 3 when its parent has another', () async {
    final bank = await fixtureBank();
    const topics = [
      TagDef(id: 'rcds', title: 'RCDs', weight: 5, children: [TagDef(id: 'types', title: 'Types', weight: 3)]),
    ];
    final yaml = writeBankYaml(bank.meta, bank.sections, topics: topics);
    final back = (await loadBank(fixtureWith({'$bankFolder/bank.yaml': yaml}), bankFolder)).bank!;
    expect(back.topicWeightOf(bank.allQuestions.first.copyWith(tags: ['types'])), 3);
  });

  test('writes a section share', () async {
    final bank = await fixtureBank();
    final sections = [
      for (final (i, s) in bank.sections.indexed) s.copyWith(share: () => i == 0 ? 100 - bank.sections.length + 1 : 1),
    ];
    final yaml = writeBankYaml(bank.meta, sections);
    final back = (await loadBank(fixtureWith({'$bankFolder/bank.yaml': yaml}), bankFolder)).bank!;
    expect(back.sections, sections);
  });

  test('topic weights round-trip through bank.yaml', () async {
    final bank = await fixtureBank();
    const topics = [
      TagDef(id: 'rcds', title: 'RCDs', weight: 5),
      TagDef(
        id: 'earthing',
        title: 'Earthing',
        weight: 2,
        children: [TagDef(id: 'bonding', title: 'Bonding')],
      ),
    ];
    final yaml = writeBankYaml(bank.meta, bank.sections, topics: topics);
    final back = (await loadBank(fixtureWith({'$bankFolder/bank.yaml': yaml}), bankFolder)).bank!;
    expect(back.topics, topics);
  });

  test('labels with colons survive a round trip', () async {
    final bank = await fixtureBank();
    final q = bank.allQuestions.first.copyWith(
      sectionId: 'part-6',
      labels: ['claude-draft', 'source: A2:2022+A3:2024'],
    );
    expect((await roundTripSection([q])).single.labels, ['claude-draft', 'source: A2:2022+A3:2024']);
  });

  test('tests.yaml round trip', () async {
    final bank = await fixtureBank();
    final yaml = writeTestsYaml(bank.tests);
    final back = (await loadBank(fixtureWith({'$bankFolder/tests.yaml': yaml}), bankFolder)).bank!;
    expect(back.tests, bank.tests);
  });

  test('newQuestionId is q- plus 8 hex', () {
    final ids = {for (var i = 0; i < 50; i++) newQuestionId(Random(i))};
    expect(ids.every(isValidQuestionId), isTrue);
    expect(ids.length, 50);
  });

  test('slugify makes kebab ids and avoids taken ones', () {
    expect(slugify('Part 4 — Protection for safety', {}), 'part-4-protection-for-safety');
    expect(slugify('Safe Isolation', {'safe-isolation'}), 'safe-isolation-2');
    expect(slugify('Safe Isolation', {'safe-isolation', 'safe-isolation-2'}), 'safe-isolation-3');
    expect(slugify('!!!', {}), 'section');
  });

  test('writer output is valid utf8 yaml', () async {
    final bank = await fixtureBank();
    expect(() => utf8.encode(writeBankYaml(bank.meta, bank.sections)), returnsNormally);
  });
}
