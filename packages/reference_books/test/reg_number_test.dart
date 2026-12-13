import 'package:reference_books/reference_books.dart';
import 'package:test/test.dart';

void main() {
  test('reads a reg number at the start of a line', () {
    expect(regAtStart('411.3.2.2 Some heading'), '411.3.2.2');
    expect(regAtStart('  701.411.3.3'), '701.411.3.3');
    expect(regAtStart('722.531.3.101 Text'), '722.531.3.101');
    expect(regAtStart('411.6\tTabbed'), '411.6');
  });

  test('ignores what is not a reg number at the start', () {
    for (final s in ['411 Chapter', 'see 411.3.2', '4113.2', '411.3.2x', '41.1 Table', '', '411.3.2.1.4.5 Too deep']) {
      expect(regAtStart(s), isNull, reason: s);
    }
  });

  test('orders reg numbers number by number', () {
    expect(compareRegs('411.3.2.9', '411.3.2.10'), lessThan(0));
    expect(compareRegs('411.3', '411.3.1'), lessThan(0));
    expect(compareRegs('701.1', '522.6'), greaterThan(0));
    expect(compareRegs('411.3.1', '411.3.1'), 0);
  });

  test('names the file for a reg', () {
    expect(chapterFile('411.3.2.2'), '41.md');
    expect(chapterFile('132.1'), '13.md');
    expect(chapterFile('701.411.3.3'), '701.md');
    expect(chapterFile('826.1.1'), '82.md');
  });

  test('counts words', () {
    expect(wordCount('  one two\nthree\t four '), 4);
    expect(wordCount(''), 0);
  });
}
