import 'package:reference_books/reference_books.dart';
import 'package:test/test.dart';

void main() {
  group('findParts', () {
    test('finds where each part starts, skipping the contents', () {
      final parts = findParts({
        4: ['PART 2', 'PART 3'],
        30: ['PART 2', 'DEFINITIONS'],
        51: ['PART 3 - ASSESSMENT OF GENERAL CHARACTERISTICS'],
      });

      expect(parts, {2: 30, 3: 51});
    });

    test('ignores form headings like PART 1:', () {
      expect(
        findParts({
          517: ['PART 1: Description of the work'],
        }),
        isEmpty,
      );
    });

    test('keeps the first page a part is named on', () {
      expect(
        findParts({
          20: ['PART 1'],
          21: ['PART 1'],
        }),
        {1: 20},
      );
    });
  });

  group('findAppendices', () {
    test('gives each appendix its pages up to the next', () {
      final appendices = findAppendices(
        {
          40: ['APPENDIX 1 (Normative)'],
          41: ['text'],
          43: ['APPENDIX 2 (Informative)'],
        },
        [40, 41, 42, 43, 44, 45],
      );

      expect(appendices, {
        'Appendix 1': [40, 41, 42],
        'Appendix 2': [43, 44, 45],
      });
    });

    test('a continued appendix heading does not start it again', () {
      final appendices = findAppendices(
        {
          40: ['APPENDIX 4 (Informative)'],
          41: ['APPENDIX 4 (Informative)'],
        },
        [40, 41, 42],
      );

      expect(appendices, {
        'Appendix 4': [40, 41, 42],
      });
    });

    test('follows the book order when the scan has pages out of order', () {
      final appendices = findAppendices(
        {
          50: ['APPENDIX 9'],
          52: ['APPENDIX 11 (Informative)'],
          53: ['APPENDIX 10 (Informative)'],
        },
        [50, 51, 53, 54, 52],
      );

      expect(appendices, {
        'Appendix 9': [50, 51],
        'Appendix 10': [53, 54],
        'Appendix 11': [52],
      });
    });

    test('skips the contents and lines that only mention an appendix', () {
      final appendices = findAppendices(
        {
          5: ['APPENDIX 1 Made-up standards', 'APPENDIX 2 Made-up list'],
          20: ['APPENDIX 1 (Normative)'],
          21: ['APPENDIX 2 gives the made-up list.'],
          22: ['APPENDIX 2'],
        },
        [5, 20, 21, 22],
      );

      expect(appendices, {
        'Appendix 1': [20, 21],
        'Appendix 2': [22],
      });
    });
  });

  group('findIndexPage', () {
    test('finds the first INDEX heading after the contents', () {
      final pages = {
        5: ['INDEX'],
        20: ['text'],
        30: ['# INDEX', 'Made-up entry 411.1'],
        31: ['INDEX'],
      };

      expect(findIndexPage(pages, [5, 20, 30, 31]), 30);
    });

    test('gives null when the book has no index', () {
      expect(
        findIndexPage(
          {
            20: ['text'],
          },
          [20],
        ),
        isNull,
      );
    });
  });

  group('findCaptions', () {
    test('normalises table ids and titles', () {
      final tables = findCaptions({
        70: ['TABLE41.6- Made-up title'],
        452: ['TABLE 4D1A - Single-core cables'],
        90: ['Table 52.3: Another one'],
      }, kind: 'table');

      expect(tables.keys, unorderedEquals(['Table 41.6', 'Table 4D1A', 'Table 52.3']));
      expect(tables['Table 41.6']!.title, 'Made-up title');
      expect(tables['Table 4D1A']!.title, 'Single-core cables');
      expect(tables['Table 52.3']!.title, 'Another one');
    });

    test('normalises figure ids, including figure markers', () {
      final figures = findCaptions({
        256: ['[Figure: Fig 702.1 — Pool zones]'],
        300: ['Figure 712.2 - Arrays'],
        301: ['Fig. 8.1 Something'],
      }, kind: 'figure');

      expect(figures.keys, unorderedEquals(['Fig 702.1', 'Fig 712.2', 'Fig 8.1']));
      expect(figures['Fig 702.1']!.title, 'Pool zones');
    });

    test('a table on two pages lists both, with the first title found', () {
      final tables = findCaptions({
        60: ['TABLE 41.1'],
        61: ['TABLE 41.1 – Maximum times', 'TABLE 41.1 again'],
      }, kind: 'table');

      expect(tables['Table 41.1']!.pages, [60, 61]);
      expect(tables['Table 41.1']!.title, 'Maximum times');
    });

    test('does not take tables for figures', () {
      expect(
        findCaptions({
          1: ['TABLE 41.1 x'],
        }, kind: 'figure'),
        isEmpty,
      );
    });
  });
}
