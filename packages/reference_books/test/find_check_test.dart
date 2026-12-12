import 'package:bank_format/bank_format.dart';
import 'package:reference_books/reference_books.dart';
import 'package:test/test.dart';

// Made-up index text: never the book's own.
const pages = '''
INDEX

- Gizmos 411.3.3 433.1
  - outdoor 522.6
- Widgets, see Gizmos
- Sprockets Table 41.1
''';

Question q(String id, String reference, String? index) => Question(
  id: id,
  sectionId: 's',
  question: 'A made-up question?',
  answers: const [Answer(text: 'a', correct: true), Answer(text: 'b')],
  reference: reference,
  find: index == null ? null : FindNote(index: index),
);

void main() {
  final index = parseIndex(pages);

  test('reads entries, sub-entries and tables', () {
    expect(index['gizmos'], {'411', '433', '522'});
    expect(index['gizmos, outdoor'], {'522'});
    expect(index['outdoor'], {'522'});
    expect(index['sprockets'], {'41'});
  });

  test('an index word that leads to the place passes', () {
    expect(checkIndexWords(index, [q('q1', 'Reg 411.3.3', 'Gizmos'), q('q2', 'Reg 411.3.2', 'sprockets')]), isEmpty);
  });

  test('an index word that is not in the index is a problem', () {
    final problems = checkIndexWords(index, [q('q1', 'Reg 411.3.3', 'Doohickeys')]);
    expect(problems.map((p) => (p.questionId, p.reason)), [('q1', 'Index word "Doohickeys" is not in the index')]);
  });

  test('an index word that leads elsewhere is a problem', () {
    final problems = checkIndexWords(index, [q('q1', 'Reg 537.2.1', 'Gizmos')]);
    expect(problems.map((p) => (p.questionId, p.reason)), [('q1', 'Index word "Gizmos" leads to 411, 433, 522, not 537')]);
  });

  test('questions with no index word or no place are not checked', () {
    expect(checkIndexWords(index, [q('q1', 'Reg 411.3.3', null), q('q2', 'Appendix 4', 'Gizmos')]), isEmpty);
  });
}
