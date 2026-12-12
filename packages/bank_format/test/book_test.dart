import 'package:bank_format/bank_format.dart';
import 'package:test/test.dart';

import 'helpers.dart';

/// The fixture with [extra] added to bank.yaml and one plain question.
MemorySource bankWith(String extra) => fixtureWith({
  '$bankFolder/bank.yaml':
      'id: bs7671\ntitle: T\n${extra}sections:\n  - id: part-6\n    title: Six\n    file: sections/part-6-inspection-testing.yaml\n',
  '$bankFolder/tests.yaml': null,
  '$bankFolder/sections/part-6-inspection-testing.yaml':
      'section: part-6\nquestions:\n  - id: q-00000001\n    question: Q\n    answers:\n'
      '      - text: a\n        correct: true\n      - b\n',
});

const outline = '''
book:
  - id: "4"
    title: Protection for safety
    children:
      - id: "43"
        title: Protection against overcurrent
        children:
          - id: "433"
            title: Protection against overload
            confused_with: ["533"]
  - id: "5"
    title: Selection and erection
    children:
      - id: "53"
        title: Switchgear
        children:
          - id: "533"
            title: Overcurrent devices
''';

const guide = '''
guide:
  - title: Part 4 or Part 5?
    text: Part 4 says what to achieve; Part 5 says how to choose the equipment.
    places: ["4", "5"]
''';

Future<LoadResult> load(MemorySource src) => loadBank(src, bankFolder);

Future<List<String>> problems(String extra) async => (await load(bankWith(extra))).issues.map((i) => i.message).toList();

void main() {
  test('reads the book outline and its confusions', () async {
    final r = await load(bankWith(outline));
    expect(r.issues, isEmpty);
    final bank = r.bank!;
    expect(bank.book.map((e) => e.id), ['4', '5']);
    expect(bank.bookEntry('433')!.confusedWith, ['533']);
    expect(bank.bookEntry('43')!.title, 'Protection against overcurrent');
    expect(bank.bookEntry('99'), isNull);
  });

  test('reads guide rules', () async {
    final r = await load(bankWith(guide));
    expect(r.issues, isEmpty);
    final rule = r.bank!.guide.single;
    expect(rule.title, 'Part 4 or Part 5?');
    expect(rule.text, startsWith('Part 4 says'));
    expect(rule.places, ['4', '5']);
  });

  test('writing then reading keeps book and guide', () async {
    final bank = (await load(bankWith(outline + guide))).bank!;
    final text = writeBankYaml(bank.meta, bank.sections, book: bank.book, guide: bank.guide);
    final again = (await load(fixtureWith({
      '$bankFolder/bank.yaml': text,
      '$bankFolder/tests.yaml': null,
    })))
        .bank!;
    expect(again.book, bank.book);
    expect(again.guide, bank.guide);
  });

  test('a bank without book or guide reads as before', () async {
    final r = await load(bankWith(''));
    expect(r.issues, isEmpty);
    expect(r.bank!.book, isEmpty);
    expect(r.bank!.guide, isEmpty);
  });

  test('duplicate book ids are an issue', () async {
    expect(await problems('book:\n  - id: "4"\n    title: A\n  - id: "4"\n    title: B\n'), contains('Duplicate book id: 4'));
  });

  test('children that are not a list are an issue, not dropped quietly', () async {
    final r = await loadBank(bankWith('book:\n  - id: "4"\n    title: Four\n    children: "41"\n'), bankFolder);
    expect(r.issues.map((i) => i.message), contains('Missing field: children must be a list'));
  });

  test('a book id that is not a place is an issue', () async {
    expect(await problems('book:\n  - id: "4x"\n    title: A\n'), contains('Not a place in the book: 4x'));
  });

  test('confusedWith must name a place in the outline', () async {
    expect(
      await problems('book:\n  - id: "4"\n    title: A\n    confused_with: ["5"]\n'),
      contains('Confused with a place not in the outline: 5'),
    );
  });

  test('guide places must be places', () async {
    expect(
      await problems('guide:\n  - title: A\n    text: B\n    places: ["4x"]\n'),
      contains('Not a place in the book: 4x'),
    );
  });

  test('a guide rule needs a title and text', () async {
    expect(await problems('guide:\n  - places: ["4"]\n'), containsAll(['Missing field: title', 'Missing field: text']));
  });
}
