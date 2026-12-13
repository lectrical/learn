import 'package:bank_format/bank_format.dart';
import 'package:test/test.dart';

import 'helpers.dart';

/// A bank with [lists] (topics, skills) and [sections], one question tagged [tags] in part-6.
MemorySource bankWith({String lists = '', String sections = _oneSection, String tags = ''}) => fixtureWith({
  '$bankFolder/bank.yaml': 'id: bs7671\ntitle: T\n${lists}sections:\n$sections',
  '$bankFolder/tests.yaml': null,
  '$bankFolder/sections/part-6-inspection-testing.yaml':
      'section: part-6\nquestions:\n  - id: q-00000001\n    question: Q\n    answers:\n'
      '      - text: a\n        correct: true\n      - b\n$tags',
});

const _oneSection = '  - id: part-6\n    title: Six\n    file: sections/part-6-inspection-testing.yaml\n';

const _weighted = '''
topics:
  - id: rcds
    title: RCDs
    weight: 5
  - id: earthing
    title: Earthing
    weight: 2
    children:
      - id: bonding
        title: Bonding
  - id: plain
    title: Plain
skills:
  - id: tables
    title: Tables
''';

Future<LoadResult> load(MemorySource src) => loadBank(src, bankFolder);

void main() {
  group('topic weight', () {
    test('reads a topic weight', () async {
      final r = await load(bankWith(lists: _weighted));
      expect(r.issues, isEmpty);
      expect(r.bank!.tagById('rcds')!.weight, 5);
      expect(r.bank!.tagById('plain')!.weight, isNull);
      expect(r.bank!.hasTopicWeights, isTrue);
    });

    test('a question takes the highest weight of its topics, and 3 with none', () async {
      final bank = (await load(bankWith(lists: _weighted))).bank!;
      Question tagged(List<String> tags) => bank.allQuestions.single.copyWith(tags: tags);

      expect(bank.topicWeightOf(tagged(['plain', 'rcds'])), 5);
      expect(bank.topicWeightOf(tagged(['plain'])), 3);
      expect(bank.topicWeightOf(tagged(['tables'])), 3);
      expect(bank.topicWeightOf(tagged([])), 3);
    });

    test("a smaller topic without a weight takes its parent's", () async {
      final bank = (await load(bankWith(lists: _weighted))).bank!;

      expect(bank.topicWeightOf(bank.allQuestions.single.copyWith(tags: ['bonding'])), 2);
    });

    test('a bank whose topics have no weights has no topic weights', () async {
      final bank = (await load(bankWith(lists: 'topics:\n  - id: plain\n    title: Plain\n'))).bank!;

      expect(bank.hasTopicWeights, isFalse);
    });

    test('a topic weight must be 1 to 5', () async {
      for (final bad in ['0', '6', '2.5', 'high']) {
        expect(await messagesFor(bankWith(lists: 'topics:\n  - id: rcds\n    title: RCDs\n    weight: $bad\n')), [
          'Weight must be a whole number from 1 to 5: rcds',
        ], reason: bad);
      }
    });

    test('skills have no weight', () async {
      expect(await messagesFor(bankWith(lists: 'skills:\n  - id: tables\n    title: Tables\n    weight: 4\n')), [
        'Skills have no weight: tables',
      ]);
    });
  });

  group('section share', () {
    const two =
        '  - id: part-6\n    title: Six\n    file: sections/part-6-inspection-testing.yaml\n    share: 70\n'
        '  - id: part-7\n    title: Seven\n    share: 30\n';

    test('reads a section share', () async {
      final r = await load(bankWith(sections: two));
      expect(r.issues, isEmpty);
      expect(r.bank!.sectionById('part-6')!.share, 70);
      expect(r.bank!.sectionById('part-7')!.share, 30);
    });

    test('top-level shares must add up to 100', () async {
      expect(await messagesFor(bankWith(sections: two.replaceFirst('share: 30', 'share: 20'))), [
        'Section shares must add up to 100, not 90',
      ]);
    });

    test('once one top-level section has a share, every top-level section needs one', () async {
      expect(await messagesFor(bankWith(sections: '$two  - id: part-8\n    title: Eight\n')), [
        'Section needs a share, as the others have one: part-8',
      ]);
    });

    test('a share must be a whole number from 1 to 100', () async {
      expect(await messagesFor(bankWith(sections: '$_oneSection    share: 0\n')), [
        'Share must be a whole number from 1 to 100: part-6',
      ]);
    });

    test('only top-level sections may have a share', () async {
      const nested =
          '  - id: part-6\n    title: Six\n    file: sections/part-6-inspection-testing.yaml\n    share: 100\n'
          '    children:\n      - id: part-6-1\n        title: One\n        share: 50\n';
      expect(await messagesFor(bankWith(sections: nested)), ['Only top-level sections can have a share: part-6-1']);
    });

    test('topSectionOf finds the top-level section above a section', () async {
      const nested =
          '  - id: part-6\n    title: Six\n    file: sections/part-6-inspection-testing.yaml\n'
          '    children:\n      - id: part-6-1\n        title: One\n';
      final bank = (await load(bankWith(sections: nested))).bank!;
      expect(bank.topSectionOf('part-6-1'), 'part-6');
      expect(bank.topSectionOf('part-6'), 'part-6');
    });
  });
}
