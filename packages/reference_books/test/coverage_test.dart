import 'package:bank_format/bank_format.dart';
import 'package:reference_books/reference_books.dart';
import 'package:test/test.dart';

Target reg(String id, {String group = '41'}) =>
    Target(TargetKind.regulation, id, '', 'lo4-protection-for-safety', 'ads', group, const []);

Question question(String id, String? reference) => Question(
  id: id,
  sectionId: 'lo4-protection-for-safety',
  question: 'Q',
  answers: const [
    Answer(text: 'right', correct: true),
    Answer(text: 'wrong'),
  ],
  reference: reference,
);

void main() {
  test('a question covers the targets its reference names', () {
    final targets = [reg('411.1'), reg('411.3.3'), reg('411.3.4'), reg('412.1')];
    final c = coverageOf(targets, [question('q-1', 'BS 7671 Reg 411.3'), question('q-2', 'BS 7671 Reg 411.1')], {});

    expect(
      {for (final e in c.covered.entries) e.key.id: e.value},
      {
        '411.1': ['q-2'],
        '411.3.3': ['q-1'],
        '411.3.4': ['q-1'],
      },
    );
    expect(c.missing.map((t) => t.id), ['412.1']);
  });

  test('a skipped target counts as done and is listed with its reason', () {
    final c = coverageOf([reg('411.1'), reg('412.1')], [], {'412.1': 'Only points to another regulation'});

    expect(c.missing.map((t) => t.id), ['411.1']);
    expect({for (final e in c.skipped.entries) e.key.id: e.value}, {'412.1': 'Only points to another regulation'});
  });

  test('a reference to a regulation that does not exist covers nothing', () {
    final c = coverageOf([reg('411.1')], [question('q-1', 'BS 7671 Reg 411.11'), question('q-2', null)], {});

    expect(c.covered, isEmpty);
    expect(c.missing.map((t) => t.id), ['411.1']);
  });
}
