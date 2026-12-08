import 'dart:convert';

import 'package:reference_books/reference_books.dart';
import 'package:test/test.dart';

Map<String, String> render({Map<int, int> parts = const {}, Map<int, List<String>> pages = const {}}) => renderBook(
  name: 'Book',
  pageCount: 9,
  pages: pages,
  regs: const [
    Regulation('411.1', 'First', [1], ['text one']),
    Regulation('412.1', '', [2, 3], ['text two', 'more']),
    Regulation('530.3.201', '', [4], ['new'], amendment: 'A3:2024'),
    Regulation('701.1', 'Pools', [5], ['text three']),
  ],
  parts: parts,
  appendices: const {
    'Appendix 1': [8, 9],
  },
  tables: const {
    'Table 41.1': Caption('Table 41.1', 'Times', [1]),
  },
  figures: const {
    'Fig 701.1': Caption('Fig 701.1', 'Zones', [5]),
  },
  amendmentDefinitions: const ['Made-up device. A device.'],
  amendmentName: 'Amendment 3:2024',
  checked: const {'proofRead': 9},
);

void main() {
  test('puts each regulation in its chapter file', () {
    final files = render();

    expect(
      files['41.md'],
      '# Chapter 41\n\n## 411.1 First  (page 1)\ntext one\n\n## 412.1  (pages 2–3)\ntext two\nmore\n',
    );
    expect(files['53.md'], '# Chapter 53\n\n## 530.3.201  (A3:2024, page 4 of the amendment)\nnew\n');
    expect(files['701.md'], startsWith('# Section 701\n\n## 701.1 Pools  (page 5)\n'));
  });

  test('writes the definitions pages and the amendment definitions', () {
    final files = render(
      parts: {2: 6, 3: 8},
      pages: {
        6: ['Term. Meaning.'],
        7: ['Other. Meaning.'],
      },
    );

    expect(
      files['part-2-definitions.md'],
      '# Part 2 Definitions\n\n## Page 6\nTerm. Meaning.\n\n## Page 7\nOther. Meaning.\n\n'
      '## Amendment 3:2024\nMade-up device. A device.\n',
    );
  });

  test('leaves out the definitions pages when the parts are not found', () {
    final files = render();

    expect(files['part-2-definitions.md'], '# Part 2 Definitions\n\n## Amendment 3:2024\nMade-up device. A device.\n');
  });

  test('indexes regs, tables, figures and appendices', () {
    final index = jsonDecode(render()['index.json']!) as Map<String, dynamic>;

    expect(index['book'], 'Book');
    expect(index['pages'], 9);
    expect(index['regs']['412.1'], {
      'title': '',
      'pages': [2, 3],
      'file': '41.md',
    });
    expect(index['regs']['530.3.201']['amendment'], 'A3:2024');
    expect(index['regs']['411.1'].containsKey('amendment'), isFalse);
    expect(index['tables']['Table 41.1'], {
      'title': 'Times',
      'pages': [1],
    });
    expect(index['figures']['Fig 701.1'], {
      'title': 'Zones',
      'pages': [5],
    });
    expect(index['appendices']['Appendix 1'], {
      'pages': [8, 9],
    });
    expect(index['checked'], {'proofRead': 9});
  });
}
