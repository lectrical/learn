import 'package:bank_format/bank_format.dart';
import 'package:reference_books/reference_books.dart';
import 'package:test/test.dart';

// Made-up index text: never the book's own.
const pages = '''
INDEX

- Gizmos 411.3.3 433.1
  - outdoor 522.6
- Widgets, see Gizmos
- Sprockets Table 41.1
''';

Question q(String id, String reference, String? index) => Question(
  id: id,
  sectionId: 's',
  question: 'A made-up question?',
  answers: const [Answer(text: 'a', correct: true), Answer(text: 'b')],
  reference: reference,
  find: index == null ? null : FindNote(index: index),
);

void main() {
  final index = parseIndex(pages);

  test('reads entries, sub-entries and tables', () {
    expect(index['gizmos'], {'411', '433', '522'});
    expect(index['gizmos, outdoor'], {'522'});
    expect(index['outdoor'], {'522'});
    expect(index['sprockets'], {'41'});
  });

  test('an index word that leads to the place passes', () {
    expect(checkIndexWords(index, [q('q1', 'Reg 411.3.3', 'Gizmos'), q('q2', 'Reg 411.3.2', 'sprockets')]), isEmpty);
  });

  test('an index word that is not in the index is a problem', () {
    final problems = checkIndexWords(index, [q('q1', 'Reg 411.3.3', 'Doohickeys')]);
    expect(problems.map((p) => (p.questionId, p.reason)), [('q1', 'Index word "Doohickeys" is not in the index')]);
  });

  test('an index word that leads elsewhere is a problem', () {
    final problems = checkIndexWords(index, [q('q1', 'Reg 537.2.1', 'Gizmos')]);
    expect(problems.map((p) => (p.questionId, p.reason)), [('q1', 'Index word "Gizmos" leads to 411, 433, 522, not 537')]);
  });

  group('the checked pages\' layout', () {
    // Made-up text in the layout of the checked index pages: main entries are plain lines, their
    // sub-entries start "- ", and a sub-entry's own sub-entries are indented. A heading with no
    // numbers of its own ends " -".
    final checked = parseIndex('''
INDEX
A
Gizmos 411.3.3
Sprockets -
- outdoor 522.6
- indoor -
  - dry 512.2
Widgets, see Gizmos
B
- loose 433.1
''');

    test('a plain line is a main entry', () {
      expect(checked['gizmos'], {'411'});
    });

    test('a heading collects its sub-entries\' places, without its dash', () {
      expect(checked['sprockets'], {'522', '512'});
      expect(checked['sprockets, outdoor'], {'522'});
      expect(checked['outdoor'], {'522'});
      expect(checked.keys.where((k) => k.contains(' -')), isEmpty);
    });

    test('a sub-entry\'s own sub-entries count for both levels above', () {
      expect(checked['indoor'], {'512'});
      expect(checked['sprockets, indoor'], {'512'});
      expect(checked['indoor, dry'], {'512'});
      expect(checked['sprockets, indoor, dry'], {'512'});
      expect(checked['dry'], {'512'});
    });

    test('a letter or a "see" line starts a new main entry', () {
      expect(checked['widgets, see gizmos'], isNull);
      expect(checked['loose'], {'433'});
      expect(checked['sprockets, loose'], isNull);
    });

    test('a "- Sec", "- Chap" or "- Appx" pointer is not part of the name, and a chapter counts', () {
      final pointers = parseIndex('''
Gadgets - Sec 443
Whatsits - Chap 41
Thingummies - Appx 4, 559.1
''');
      expect(pointers['gadgets'], {'443'});
      expect(pointers['whatsits'], {'41'});
      expect(pointers['thingummies'], {'559'});
      expect(pointers.keys.where((k) => k.contains(' - ')), isEmpty);
    });

    test('a "Sec" or "Appx" pointer with no dash is not part of the name', () {
      final bare = parseIndex('''
Doodads -
- where it is damp Sec 422
- in tables Appx 4, 523.1
Conductive part 411.3.1.1
''');
      expect(bare['doodads, where it is damp'], {'422'});
      expect(bare['doodads, in tables'], {'523'});
      expect(bare['conductive part'], {'411'});
    });

    test('a dash with no space before it is not part of the name', () {
      final dashed = parseIndex('''
Doodads -
- protection by- 418.1
''');
      expect(dashed['doodads, protection by'], {'418'});
      expect(dashed.keys.where((k) => k.endsWith('-')), isEmpty);
    });

    test('a "(see also …)" note is not part of the name', () {
      final seeAlso = parseIndex('''
Gizmos (see also Widgets) -
- outdoor 522.6
Sprockets (see Gizmos) 433.1
''');
      expect(seeAlso['gizmos, outdoor'], {'522'});
      expect(seeAlso['sprockets'], {'433'});
      expect(seeAlso.keys.where((k) => k.contains('see')), isEmpty);
    });

    test('a page read as a table: entry and numbers, and rows that carry on the entry above', () {
      final table = parseIndex('''
| | |
|---|---|
| Doohickeys, outdoor | 522.6 |
| | 714.1 |
| - in tents | 711.1 |
| Thingamajigs | Part 2 |
''');
      expect(table['doohickeys, outdoor'], {'522', '714', '711'});
      expect(table['in tents'], {'711'});
      expect(table['doohickeys, outdoor, in tents'], {'711'});
      expect(table.keys.where((k) => k.contains('|')), isEmpty);
    });
  });

  test('the index starts on the page headed INDEX, not where the contents list it', () {
    final book = [
      '<!-- page 1 -->\nContents\nPart 1\nIndex\nAppendix 1',
      '<!-- page 2 -->\n## 411.3.3\n- made-up text 411.3.3',
      '<!-- page 3 -->\nINDEX\nGizmos 411.3.3',
      '<!-- page 4 -->\n- outdoor 522.6',
    ];
    expect(indexStartPage(book), 2);
    expect(indexStartPage(book.sublist(0, 2)), -1);
  });

  test('questions with no index word or no place are not checked', () {
    expect(checkIndexWords(index, [q('q1', 'Reg 411.3.3', null), q('q2', 'Appendix 4', 'Gizmos')]), isEmpty);
  });
}
