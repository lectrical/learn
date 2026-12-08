import 'package:reference_books/reference_books.dart';
import 'package:test/test.dart';

void main() {
  test('drops a page whose printed page number was already seen', () {
    final pages = {
      1: ['<!-- page 1, printed page 10 -->', 'first'],
      2: ['<!-- page 2, printed page 11 -->', 'second'],
      3: ['<!-- page 3, printed page 10 -->', 'first'],
      4: ['<!-- page 4, printed page 12 -->', 'third'],
    };

    final kept = dropRepeatedPages(pages);

    expect(kept.keys, [1, 2, 4]);
    expect(kept[4], pages[4]);
    expect(repeatedPages(pages), {3: 1});
  });

  test('keeps a page whose printed number clashes but whose words differ', () {
    final pages = {
      1: ['<!-- page 1, printed page 10 -->', 'made-up text about earthing conductors'],
      2: ['<!-- page 2, printed page 10 -->', 'other made-up text about isolation and switching'],
    };

    expect(dropRepeatedPages(pages).keys, [1, 2]);
    expect(repeatedPages(pages), isEmpty);
  });

  test('puts numbered pages in printed order, leaving the others in place', () {
    final pages = {
      1: ['<!-- page 1, printed page none -->'],
      2: ['<!-- page 2, printed page 10 -->'],
      3: ['<!-- page 3, printed page 13 -->'],
      4: ['<!-- page 4, printed page 11 -->'],
      5: ['<!-- page 5, printed page 12 -->'],
      6: ['no heading'],
    };

    expect(bookOrder(pages), [1, 2, 4, 5, 3, 6]);
  });

  test('keeps every page with no printed page number, or no heading', () {
    final pages = {
      1: ['<!-- page 1, printed page none -->', 'a'],
      2: ['<!-- page 2, printed page none -->', 'b'],
      3: ['no heading'],
      4: ['no heading either'],
    };

    expect(dropRepeatedPages(pages).keys, [1, 2, 3, 4]);
  });
}
