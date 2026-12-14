import 'package:bank_format/bank_format.dart';
import 'package:test/test.dart';

void main() {
  test('a regulation gives its part, chapter and section', () {
    expect(placeOf('BS 7671 Reg 411.3.3'), const Place(part: '4', chapter: '41', section: '411'));
  });

  test('a chapter table gives its chapter', () {
    expect(placeOf('BS 7671 Table 41.1 (note) and Reg 411.5'), const Place(part: '4', chapter: '41', section: '411'));
    expect(placeOf('BS 7671 Table 54.7'), const Place(part: '5', chapter: '54'));
  });

  test('a section or chapter on its own', () {
    expect(placeOf('BS 7671 Section 537'), const Place(part: '5', chapter: '53', section: '537'));
    expect(placeOf('BS 7671 Chapter 46 and Section 537'), const Place(part: '4', chapter: '46'));
  });

  test('a Part on its own gives just the Part', () {
    expect(placeOf('BS 7671 Part 2 (Definitions)'), const Place(part: '2'));
    expect(placeOf('BS 7671 Part 2 (Definitions) and Appendix 2'), const Place(part: '2'));
    expect(placeOf('BS 7671 Part 8'), const Place(part: '8'));
  });

  test('a chapter or section wins over its Part', () {
    expect(placeOf('BS 7671 Part 4, Chapter 41'), const Place(part: '4', chapter: '41'));
  });

  test('Part 7 sections stand in as chapters', () {
    expect(placeOf('BS 7671 Reg 701.411.3.3'), const Place(part: '7', chapter: '701'));
  });

  test('a reference it cannot place gives null', () {
    for (final r in [
      null,
      '',
      'BS 7671 Appendix 4, Table 4D1A',
      'IET Guidance Note 3 and On-Site Guide',
    ]) {
      expect(placeOf(r), isNull, reason: r);
    }
  });

  test('another document first, then the book', () {
    expect(placeOf('ESQCR 2002 Reg 24(1); BS 7671 Section 542'), const Place(part: '5', chapter: '54', section: '542'));
  });

  test('ids name places too', () {
    expect(placeFromId('4'), const Place(part: '4'));
    expect(placeFromId('43'), const Place(part: '4', chapter: '43'));
    expect(placeFromId('533'), const Place(part: '5', chapter: '53', section: '533'));
    expect(placeFromId('701'), const Place(part: '7', chapter: '701'));
    expect(placeFromId('x'), isNull);
    expect(placeFromId('4x'), isNull);
  });

  test('the deepest id is the most exact place', () {
    expect(const Place(part: '4', chapter: '41', section: '411').deepest, '411');
    expect(const Place(part: '4', chapter: '46').deepest, '46');
  });
}
