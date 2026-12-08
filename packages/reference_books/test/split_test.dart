import 'package:reference_books/reference_books.dart';
import 'package:test/test.dart';

void main() {
  test('splits regulations at their headings, across pages', () {
    final regs = splitRegulations({
      1: ['411.1 First', 'a', '411.2 Second', 'b'],
      2: ['c', '411.3 Third'],
    });

    expect(regs.map((r) => r.number), ['411.1', '411.2', '411.3']);
    expect(regs[0].title, 'First');
    expect(regs[0].lines, ['a']);
    expect(regs[1].lines, ['b', 'c']);
    expect(regs[1].pages, [1, 2]);
    expect(regs[2].pages, [2]);
    expect(regs[2].lines, isEmpty);
  });

  test('drops numbers that break the order', () {
    final regs = splitRegulations({
      1: ['411.1 A', '411.2 B', '132.1 is referred to here', '411.3 C'],
    });

    expect(regs.map((r) => r.number), ['411.1', '411.2', '411.3']);
    expect(regs[1].lines, ['132.1 is referred to here']);
  });

  test('keeps the real heading when the line before starts with the same number', () {
    final regs = splitRegulations({
      1: ['411.1 A', '411.2 applies as well', '411.2 Real heading', 'x'],
    });

    expect(regs.map((r) => r.number), ['411.1', '411.2']);
    expect(regs[1].title, 'Real heading');
    expect(regs[0].lines, ['411.2 applies as well']);
  });

  test('ignores an index at the back', () {
    final regs = splitRegulations(
      {
        1: ['411.1 Body one', 'text'],
        2: ['411.2 Body two', 'text'],
        3: ['722.1 Body three', 'text'],
        4: ['411.1 Index entry', '411.2 Index entry'],
      },
      stopPages: {4},
    );

    expect(regs.map((r) => r.number), ['411.1', '411.2', '722.1']);
    expect(regs.map((r) => r.title), ['Body one', 'Body two', 'Body three']);
    expect(regs[2].pages, [3]);
  });

  test('stops at the start of a part or appendix', () {
    final regs = splitRegulations(
      {
        2: ['133.1 Last of part one', 'more'],
        3: ['PART 2', 'Definitions text'],
      },
      stopPages: {3},
    );

    expect(regs.single.lines, ['more']);
    expect(regs.single.pages, [2]);
  });

  test('an empty title is allowed', () {
    expect(
      splitRegulations({
        1: ['411.6'],
      }).single.title,
      '',
    );
  });
}
