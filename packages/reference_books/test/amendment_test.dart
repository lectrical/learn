import 'package:reference_books/reference_books.dart';
import 'package:test/test.dart';

/// A made-up amendment laid out like the real one: front matter, new definitions, a new
/// regulation, then the index.
final amendmentPages = {
  5: ['Introduction to Amendment 9', 'It adds one regulation, 530.3.201, and two definitions.', '5'],
  8: ['PART 2', 'DEFINITIONS', 'Made-up device. A device made up for this test.', 'Other device. Another one.', '8'],
  9: ['CHAPTER 53', 'MADE-UP HEADING', '530.3.201', 'New made-up requirement text.', 'NOTE: A note.', '9'],
  10: ['INDEX', 'Made-up device', '530.3.201'],
};

void main() {
  test('reads the new regulation, without the index or bare page numbers', () {
    final amendment = readAmendment(amendmentPages, 'A9:2030');

    expect(amendment.regs.map((r) => r.number), ['530.3.201']);
    final reg = amendment.regs.single;
    expect(reg.lines, ['New made-up requirement text.', 'NOTE: A note.']);
    expect(reg.amendment, 'A9:2030');
  });

  test('leaves out a contents page, even though it lists the index', () {
    final pages = {
      3: ['CONTENTS', 'PART 2 DEFINITIONS', '8', 'CHAPTER 53', '9', 'INDEX', '10'],
      ...amendmentPages,
    };

    final amendment = readAmendment(pages, 'A9:2030');

    expect(amendment.regs.map((r) => r.number), ['530.3.201']);
    expect(amendment.definitions, hasLength(2));
  });

  test('reads the new definitions', () {
    final amendment = readAmendment(amendmentPages, 'A9:2030');

    expect(amendment.definitions, ['Made-up device. A device made up for this test.', 'Other device. Another one.']);
  });

  test('adds an amendment regulation in number order, marked', () {
    final regs = [
      const Regulation('530.3.1', '', [140], ['a']),
      const Regulation('531.1', '', [141], ['b']),
    ];

    final result = applyAmendment(regs, readAmendment(amendmentPages, 'A9:2030'));

    expect(result.map((r) => r.number), ['530.3.1', '530.3.201', '531.1']);
    expect(result[1].amendment, 'A9:2030');
  });

  test('replaces a regulation with the same number', () {
    final regs = [
      const Regulation('530.3.201', 'Old', [140], ['old text']),
    ];

    final result = applyAmendment(regs, readAmendment(amendmentPages, 'A9:2030'));

    expect(result, hasLength(1));
    expect(result.single.lines, ['New made-up requirement text.', 'NOTE: A note.']);
  });
}
