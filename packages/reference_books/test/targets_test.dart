import 'dart:convert';

import 'package:reference_books/reference_books.dart';
import 'package:test/test.dart';

/// A made-up `.regs` folder: chapter 41, section 701, definitions and an index with two tables.
Map<String, String> madeUpBook() => {
  '41.md':
      '# Chapter 41\n'
      '\n## 411 Made-up heading  (page 1)\n'
      '\n## 411.1 General  (page 1)\nEvery widget shall be grounded.\n'
      '\n## 411.2 Not used  (page 1)\n'
      '\n## 411.3  (page 2)\nDeleted by an amendment.\n'
      '\n## 411.3.3 Extra protection  (page 2)\nSockets shall have a trip device.\n'
      '\n## 412.1  (page 3)\nPlain text with no title.\n',
  '701.md': '# Section 701\n\n## 701.1 Scope  (page 4)\nWet rooms.\n',
  'part-2-definitions.md':
      '# Part 2 Definitions\n\n## Page 5\n'
      'For the purposes of this made-up book, the following terms and definitions apply here.\n'
      'Widget. A small made-up thing.\nNOTE: Widgets are not real. They are invented.\n'
      'Trip device (TD), {411}. A device that trips.\n'
      'Trip rating, Itr {411}. How much it takes to trip.\n',
  'index.json': jsonEncode({
    'regs': {},
    'tables': {
      'Table 41.1': {
        'title': 'Times',
        'pages': [2, 9],
      },
      'Table 4A': {
        'title': 'Sizes',
        'pages': [7, 8],
      },
    },
    'appendices': {
      'Appendix 4': {
        'pages': [7, 8],
      },
      'Appendix 5': {
        'pages': [9],
      },
    },
  }),
};

Target target(List<Target> targets, String id) => targets.singleWhere((t) => t.id == id);

void main() {
  group('findTargets', () {
    test('a regulation with text is a target; Not used, Deleted and empty ones are not', () {
      final ids = findTargets(madeUpBook()).where((t) => t.kind == TargetKind.regulation).map((t) => t.id);

      expect(ids, ['411.1', '411.3.3', '412.1', '701.1']);
    });

    test('a regulation keeps its title, text and chapter', () {
      final t = target(findTargets(madeUpBook()), '411.3.3');

      expect(t.title, 'Extra protection');
      expect(t.text, ['Sockets shall have a trip device.']);
      expect(t.group, '41');
      expect(target(findTargets(madeUpBook()), '701.1').group, '701');
    });

    test('a one-line regulation, its text on the heading line, is a target', () {
      final book = madeUpBook()
        ..['41.md'] = [
          '# Chapter 41',
          '## 411.4 Every gadget shall be labelled with its rating.  (page 1)',
          '## 411.5 Gadgets  (page 1)',
        ].join('\n');

      expect(findTargets(book).map((t) => t.id), containsAll(['411.4', '411.5']));
    });

    test('a heading over smaller regulations is not a target, nor is one reserved', () {
      final book = madeUpBook()
        ..['41.md'] = [
          '# Chapter 41',
          '## 410 Introduction to the made-up chapter  (page 1)',
          '## 411.6 Requirements for made-up gadgets in all places  (page 1)',
          '## 411.6.1 Gadgets shall be fixed.  (page 1)',
          '## 411.7 Reserved for future use  (page 1)',
        ].join('\n');

      expect(findTargets(book).where((t) => t.group == '41').map((t) => t.id), ['411.6.1']);
    });

    test('a parent regulation with its own text is a target', () {
      final book = madeUpBook()..['41.md'] = '# Chapter 41\n\n## 411 Heading  (page 1)\nIts own text.\n';

      expect(findTargets(book).map((t) => t.id), contains('411'));
    });

    test('each Part 2 definition line is a target named by its term', () {
      final defs = findTargets(madeUpBook()).where((t) => t.kind == TargetKind.definition).toList();

      expect(defs.map((t) => t.id), ['Widget', 'Trip device (TD)', 'Trip rating, Itr']);
      expect(defs.first.text, ['Widget. A small made-up thing.', 'NOTE: Widgets are not real. They are invented.']);
      expect(defs.every((t) => t.group == 'definitions' && t.section == 'lo2-definitions'), isTrue);
    });

    test('only tables in the appendices are targets, with the text of their pages there', () {
      final pages = {
        7: ['Table 4A sizes', '1.5 2.5'],
        8: ['4 6'],
        9: ['Not this table'],
      };
      final tables = findTargets(madeUpBook(), pages: pages).where((t) => t.kind == TargetKind.table).toList();

      expect(tables.map((t) => t.id), ['Table 4A']);
      expect(tables.single.title, 'Sizes');
      expect(tables.single.group, 'Appendix 4');
      expect(tables.single.text, ['Table 4A sizes', '1.5 2.5', '4 6']);
    });

    test('each target goes to its learning-outcome section', () {
      expect(sectionFor('110.1'), 'lo1-scope-principles');
      expect(sectionFor('312.2'), 'lo3-general-characteristics');
      expect(sectionFor('411.3.3'), 'lo4-protection-for-safety');
      expect(sectionFor('522.6.202'), 'lo5-selection-erection');
      expect(sectionFor('643.8'), 'lo6-inspection-testing');
      expect(sectionFor('701.1'), 'lo7-special-locations');
      expect(sectionFor('826.1.1'), 'lo8-part-8-appendices');
      expect(
        target(
          findTargets(
            madeUpBook(),
            pages: {
              7: ['x'],
            },
          ),
          'Table 4A',
        ).section,
        'lo8-part-8-appendices',
      );
    });
  });

  group('topics', () {
    final keys = readTopicKeys(
      '# made up\nrcd: [411.3.3]\nads: [411, Appendix 4]\nshock: [41]\nwet: [7]\nterms: [Part 2]\nother: [Appendix]\n',
    );
    Target reg(String id) => Target(TargetKind.regulation, id, '', '', '', '', const []);
    Target table(String appendix) => Target(TargetKind.table, 'Table X', '', '', '', appendix, const []);

    test('keys are read as written, so 643.10 is not 643.1', () {
      expect(readTopicKeys('testing: [643.10, "Appendix 3", 7]\n'), {
        'testing': ['643.10', 'Appendix 3', '7'],
      });
    });

    test('the longest topic key wins', () {
      expect(topicFor(reg('411.3.3.1'), keys), 'rcd');
      expect(topicFor(reg('411.3.3'), keys), 'rcd');
      expect(topicFor(reg('411.4'), keys), 'ads');
      expect(topicFor(reg('412.1'), keys), 'shock');
    });

    test("a part key covers its regulations but not another part's", () {
      expect(topicFor(reg('701.1'), keys), 'wet');
      expect(topicFor(reg('611.1'), keys), isNull);
      expect(topicFor(reg('411.33'), keys), 'ads');
    });

    test('appendix tables and definitions get their topics', () {
      expect(topicFor(table('Appendix 4'), keys), 'ads');
      expect(topicFor(table('Appendix 14'), keys), 'other');
      expect(topicFor(Target(TargetKind.definition, 'Widget', '', '', '', 'definitions', const []), keys), 'terms');
    });
  });

  group('covers', () {
    test('a reference covers its regulation and the ones under it, and nothing else', () {
      final c = readReference('BS 7671 Reg 411.3');
      Target reg(String id) => Target(TargetKind.regulation, id, '', '', '', '', const []);

      expect(covers(c, reg('411.3')), isTrue);
      expect(covers(c, reg('411.3.3')), isTrue);
      expect(covers(c, reg('411.33')), isFalse);
      expect(covers(c, reg('411')), isFalse);
    });

    test('tables and definitions are covered when named', () {
      final c = readReference('BS 7671 Table 4A; BS 7671 Part 2 (Definitions): Widget');

      expect(covers(c, Target(TargetKind.table, 'Table 4A', '', '', '', '', const [])), isTrue);
      expect(covers(c, Target(TargetKind.definition, 'Widget', '', '', '', '', const [])), isTrue);
      expect(covers(c, Target(TargetKind.definition, 'Gadget', '', '', '', '', const [])), isFalse);
    });
  });

  test('the reference written for a target covers it', () {
    final targets = [
      const Target(TargetKind.regulation, '411.3.3', '', '', '', '', []),
      const Target(TargetKind.table, 'Table 4D1A', '', '', '', '', []),
      const Target(TargetKind.definition, 'Residual current device (RCD)', '', '', '', '', []),
    ];

    expect(targets.map(referenceFor), [
      'BS 7671 Reg 411.3.3',
      'BS 7671 Table 4D1A',
      'BS 7671 Part 2 (Definitions): Residual current device (RCD)',
    ]);
    for (final t in targets) {
      expect(covers(readReference(referenceFor(t)), t), isTrue, reason: t.id);
    }
  });

  group('batchTargets', () {
    Target inGroup(String group, int i) => Target(TargetKind.regulation, '$group.$i', '', '', '', group, const []);

    test('batches hold about 25 and never cross a chapter', () {
      final targets = [for (var i = 0; i < 30; i++) inGroup('41', i), for (var i = 0; i < 3; i++) inGroup('42', i)];
      final batches = batchTargets(targets);

      expect(batches.map((b) => b.length), [15, 15, 3]);
      expect(batches.every((b) => b.map((t) => t.group).toSet().length == 1), isTrue);
      expect(batches.expand((b) => b).toList(), targets);
    });
  });

  test('targets survive a trip through JSON', () {
    final targets = findTargets(madeUpBook());

    expect(targetsFromJson(targetsToJson(targets)).map((t) => t.toJson()), targets.map((t) => t.toJson()));
  });
}
