import 'package:reference_books/reference_books.dart';
import 'package:test/test.dart';

void main() {
  test('reads one regulation', () {
    final c = readReference('BS 7671 Reg 643.3.2');

    expect(c.regs, {'643.3.2'});
    expect(c.tables, isEmpty);
    expect(c.definitions, isEmpty);
  });

  test('reads a list of regulations', () {
    expect(readReference('BS 7671 Regs 110.1 and 110.2').regs, {'110.1', '110.2'});
    expect(readReference('BS 7671 Regs 411.3.2, 411.3.3 & 411.4.1').regs, {'411.3.2', '411.3.3', '411.4.1'});
  });

  test('reads a table', () {
    expect(readReference('BS 7671 Table 41.1').tables, {'Table 41.1'});
    expect(readReference('BS 7671 Appendix 4, TABLE 4d1a').tables, {'Table 4D1A'});
    final both = readReference('BS 7671 Reg 434.5.2 and Table 43.1');
    expect(both.regs, {'434.5.2'});
    expect(both.tables, {'Table 43.1'});
  });

  test('reads a definition term', () {
    expect(readReference('BS 7671 Part 2 (Definitions): Earthing').definitions, {'Earthing'});
    expect(readReference('BS 7671 Part 2 (Definitions): Residual current device (RCD)').definitions, {
      'Residual current device (RCD)',
    });
  });

  test('a bare chapter, section, part or appendix covers nothing', () {
    for (final reference in [
      'BS 7671 Chapter 33',
      'BS 7671 Section 433',
      'BS 7671 Part 8',
      'BS 7671 Appendix 5',
      'BS 7671 Part 2 (Definitions)',
    ]) {
      final c = readReference(reference);
      expect([...c.regs, ...c.tables, ...c.definitions], isEmpty, reason: reference);
    }
  });

  test('a number in words, like system figures, is not read as a regulation', () {
    expect(readReference('BS 7671 Reg 312.2 (system figures)').regs, {'312.2'});
  });

  test('a reference without the book named is read as BS 7671', () {
    final c = readReference('Reg 411.3.2.2, Table 41.1');

    expect(c.regs, {'411.3.2.2'});
    expect(c.tables, {'Table 41.1'});
    expect(readReference('Regs 110.1 and 110.2; IET Guidance Note 3 Reg 611.2.3').regs, {'110.1', '110.2'});
  });

  test('the book written other ways, or after the regulation, is still read', () {
    for (final reference in [
      'BS7671 Reg 411.3.2',
      'bs 7671 reg 411.3.2',
      'Reg 411.3.2 of BS 7671',
      'Regulation 411.3.2 (BS 7671)',
      'BS 7671:2018+A2:2022 Reg 411.3.2',
    ]) {
      expect(readReference(reference).regs, {'411.3.2'}, reason: reference);
    }
    expect(readReference('Table 41.1 of bs7671').tables, {'Table 41.1'});
  });

  test('a full stop after the last regulation does not hide it', () {
    expect(readReference('BS 7671 Reg 411.3.2.2.').regs, {'411.3.2.2'});
    expect(readReference('Regs 411.3.2 and 411.3.3.').regs, {'411.3.2', '411.3.3'});
  });

  test("another document's regulations are not read as BS 7671's", () {
    expect(readReference('ESQCR 2002 Reg 9(4); BS 7671 Section 708').regs, isEmpty);
  });
}
