import 'package:reference_books/reference_books.dart';
import 'package:test/test.dart';

/// A made-up page whose words are all different from other pages' words.
List<String> pageText(int n) => ['heading$n alpha$n bravo$n', 'charlie$n delta$n echo$n 411.$n.1'];

BookReadings book(Map<int, List<String>> pages, {String label = 'windows'}) {
  final count = pages.keys.fold(0, (a, b) => a > b ? a : b);
  return BookReadings(count, {label: pages});
}

void main() {
  test('maps pages that drift by two', () {
    final main = book({for (var n = 1; n <= 20; n++) n: pageText(n)}, label: 'layer');
    final cross = book({for (var n = 1; n <= 20; n++) n + 2: pageText(n)}, label: 'cross-windows');

    final map = mapPages(main, cross);

    expect(map[5], 7);
    expect(map[20], 22);
  });

  test('uses every reading of a page together', () {
    final main = BookReadings(1, {
      'layer': {
        1: ['heading1 alpha1'],
      },
      'windows': {
        1: ['bravo1 charlie1 delta1 echo1'],
      },
    });
    final cross = book({1: pageText(1)});

    expect(mapPages(main, cross), {1: 1});
  });

  test('leaves a blank page unmapped', () {
    final main = book({
      1: pageText(1),
      2: <String>[],
      3: ['a b c'],
    });
    final cross = book({
      1: pageText(1),
      2: <String>[],
      3: ['a b c'],
    });

    expect(mapPages(main, cross), {1: 1});
  });

  test('leaves a page with no likeness unmapped', () {
    final main = book({1: pageText(1), 2: pageText(2)});
    final cross = book({1: pageText(1), 2: pageText(99)});

    expect(mapPages(main, cross), {1: 1});
  });

  test('looks only within the window', () {
    final main = book({1: pageText(1)});
    final cross = book({12: pageText(1)});

    expect(mapPages(main, cross), isEmpty);
    expect(mapPages(main, cross, window: 11), {1: 12});
  });

  test('prefers the nearer page on a tie', () {
    final main = book({5: pageText(5)});
    final cross = book({3: pageText(5), 6: pageText(5)});

    expect(mapPages(main, cross), {5: 6});
  });
}
