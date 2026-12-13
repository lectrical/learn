import 'package:reference_books/reference_books.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  group('alignTokens', () {
    test('aligns equal words and pairs same-length gaps', () {
      final align = alignTokens(['the', 'limit', 'is', '0.4', 's'], ['the', 'limit', 'is', '0.04', 's']);

      expect(align, [0, 1, 2, 3, 4]);
    });

    test('leaves words without a partner when the gap lengths differ', () {
      final align = alignTokens(['a', 'b', 'c', 'd'], ['a', 'x', 'y', 'z', 'd']);

      expect(align, [0, null, null, 4]);
    });

    test('copes with an empty side', () {
      expect(alignTokens(['a', 'b'], []), [null, null]);
      expect(alignTokens([], ['a']), isEmpty);
    });
  });

  group('combinePage', () {
    test('takes the reading most of them share', () {
      final page = combinePage({
        'layer': ['Earth fault lcop impedance'],
        'windows': ['Earth fault loop impedance'],
        'tesseract': ['Earth fault loop impedance'],
      });

      expect(page.lines, ['Earth fault loop impedance']);
    });

    test('breaks a tie by priority', () {
      final page = combinePage({
        'tesseract': ['rated current 32 A'],
        'windows': ['rated current 22 A'],
      });

      expect(page.lines, ['rated current 22 A']);
    });

    test('lists every disagreement, even one the vote settles', () {
      final page = combinePage({
        'layer': ['first line', 'limit 0.4 s'],
        'windows': ['first line limit 0.04 s'],
        'tesseract': ['first line limit 0.4 s'],
        'cross-windows': ['first line limit 0.4 s'],
      });

      expect(page.lines, ['first line', 'limit 0.4 s']);
      expect(page.doubts, hasLength(1));
      final doubt = page.doubts.single;
      expect(doubt.line, 2);
      expect(doubt.chosen, '0.4');
      expect(doubt.number, isTrue);
      expect(doubt.readings, {'layer': '0.4', 'windows': '0.04', 'tesseract': '0.4', 'cross-windows': '0.4'});
    });

    test('a word disagreement is not marked as a number', () {
      final page = combinePage({
        'layer': ['the cable'],
        'windows': ['the cabie'],
      });

      expect(page.doubts.single.number, isFalse);
    });

    test('keeps the base text when readings are out of step', () {
      final base = ['alpha bravo charlie delta echo foxtrot'];
      final page = combinePage({
        'layer': base,
        'windows': ['foxtrot echo delta charlie bravo alpha'],
      });

      for (final word in base.single.split(' ')) {
        expect(page.lines.join(' '), contains(word));
      }
    });

    test('a number no other reading matches is a doubt, as when a table is read in another order', () {
      final page = combinePage({
        'layer': ['0.4 0.2 5 0.8 1.5 0.07'],
        'windows': ['0.4 0.8 0.2 1.5 5 0.07'],
        'tesseract': ['0.4 0.8 0.2 1.5 5 0.07'],
      });

      expect(page.lines.single, '0.4 0.2 5 0.8 1.5 0.07');
      final doubted = {for (final d in page.doubts) d.chosen};
      expect(doubted, isNotEmpty);
      expect(page.doubts.every((d) => d.number), isTrue);
      expect(doubted, isNot(contains('0.4')));
    });

    test('a word without digits that no other reading matches is not a doubt', () {
      final page = combinePage({
        'layer': ['alpha bravo charlie'],
        'windows': ['bravo charlie'],
      });

      expect(page.doubts, isEmpty);
    });

    test('uses the text layer as the base when it has enough words', () {
      final page = combinePage({
        'layer': [words(25, word: 'layer')],
        'windows': [words(30, word: 'windows')],
      });

      expect(page.base, 'layer');
    });

    test('falls back when the text layer is missing or nearly empty', () {
      expect(
        combinePage({
          'layer': ['3'],
          'windows': [words(25)],
          'tesseract': [words(25)],
        }).base,
        'windows',
      );
      expect(
        combinePage({
          'windows': [words(5)],
          'tesseract': [words(8)],
        }).base,
        'tesseract',
      );
    });

    test('an empty page gives no lines and no doubts', () {
      final page = combinePage({
        'windows': <String>[],
        'tesseract': [''],
      });

      expect(page.lines, isEmpty);
      expect(page.doubts, isEmpty);
    });
  });
}
