import 'package:reference_books/reference_books.dart';
import 'package:test/test.dart';

void main() {
  test('finds a number that differs', () {
    final mismatches = compareNumbers('Limit 0.4 s at 230 V', 'Limit 0.04 s at 230 V');

    expect(mismatches, hasLength(1));
    expect(mismatches.single.first, '0.4');
    expect(mismatches.single.second, '0.04');
    expect(mismatches.single.context, 'Limit 0.4 s at 230 V');
  });

  test('finds a number only one side has', () {
    final onlyFirst = compareNumbers('| 1.5 | 16 | 20 |', '| 1.5 | 20 |');
    final onlySecond = compareNumbers('Rated 32 A', 'Rated 32 A\nNote 3');

    expect(onlyFirst.single.first, '16');
    expect(onlyFirst.single.second, '');
    expect(onlySecond.single.first, '');
    expect(onlySecond.single.second, '3');
    expect(onlySecond.single.context, 'Note 3');
  });

  test('no mismatches when the numbers agree, whatever the words', () {
    expect(compareNumbers('Table 41.1 gives 0.4 s', 'TABLE 41.1\n| 0.4 |'), isEmpty);
  });

  test('ignores comment lines, such as the page heading', () {
    final mismatches = compareNumbers('<!-- page 65, printed page 64 -->\nRated 32 A', '<!-- page 65 -->\nRated 32 A');

    expect(mismatches, isEmpty);
  });

  test('reads 1,000 and 0.4 as single numbers', () {
    final mismatches = compareNumbers('1,000 and 0.4', '1,000 and 0.5');

    expect(mismatches.single.first, '0.4');
  });
}
