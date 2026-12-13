import 'package:bank_format/bank_format.dart';
import 'package:test/test.dart';

import 'helpers.dart';

const base = 'id: q-00000001\n    question: A 20 A circuit supplies mobile equipment used outdoors. Which RCD\'s rating?\n'
    '    answers:\n      - text: "30 mA"\n        correct: true\n      - "100 mA"\n'
    '    reference: BS 7671 Reg 411.3.3\n';

const note = '    find:\n'
    '      keys: [mobile equipment, outdoors]\n'
    '      why: Chapter 41 says when extra protection is needed.\n'
    '      not_here: "531"\n'
    '      not_here_why: Section 531 is about choosing the device.\n'
    '      index: Socket-outlets\n'
    '      place: "411"\n';

Future<LoadResult> load(String yaml) => loadBank(withQuestion(yaml), bankFolder);

Future<Question> only(String yaml) async => (await load(yaml)).bank!.questionsBySection['part-6']!.single;

void main() {
  test('reads a find note', () async {
    final r = await load(base + note);
    expect(r.issues, isEmpty);
    final f = r.bank!.questionsBySection['part-6']!.single.find!;
    expect(f.keys, ['mobile equipment', 'outdoors']);
    expect(f.why, startsWith('Chapter 41'));
    expect(f.notHere, '531');
    expect(f.notHereWhy, startsWith('Section 531'));
    expect(f.index, 'Socket-outlets');
    expect(f.place, '411');
  });

  test('writing then reading keeps the find note', () async {
    final q = await only(base + note);
    final text = writeSectionYaml('part-6', [q]);
    final again = (await loadBank(
      fixtureWith({'$bankFolder/sections/part-6-inspection-testing.yaml': text}),
      bankFolder,
    ))
        .bank!
        .questionsBySection['part-6']!
        .single;
    expect(again.find, q.find);
    expect(again, q);
  });

  test('a key word not in the question is an issue', () async {
    final r = await load('$base    find:\n      keys: [sauna]\n');
    expect(r.issues.map((i) => i.message), contains('Key word not in the question: "sauna"'));
  });

  test('key words match whatever the case and punctuation', () async {
    final r = await load('$base    find:\n      keys: [rcd, Rating, Mobile Equipment]\n');
    expect(r.issues, isEmpty);
    expect(containsKey('mobile equipment, outdoors', 'Mobile Equipment'), isTrue);
    expect(containsKey("Which RCD's rating?", 'RCD'), isTrue);
    expect(containsKey('outdoorsy', 'outdoors'), isFalse);
  });

  test('a find note of the wrong shape is an issue, not dropped quietly', () async {
    for (final bad in ['    find: RCD\n', '    find:\n      keys: RCD\n']) {
      final r = await load('$base$bad');
      expect(r.issues.map((i) => i.message), contains('Missing field: find must be a map with keys as a list'), reason: bad);
    }
  });

  test('a key word with a comma in it is an issue', () async {
    final r = await load('$base    find:\n      keys: ["test, inspect"]\n');
    expect(r.issues.map((i) => i.message), contains('Key word can\'t contain a comma: "test, inspect"'));
  });

  test('notHere must be a place', () async {
    final r = await load('$base    find:\n      not_here: "5x3"\n');
    expect(r.issues.map((i) => i.message), contains('Not here must be a place in the book: 5x3'));
  });

  test('find.place overrides the reference', () async {
    final q = await only('$base    find:\n      place: "533"\n');
    expect(placeOfQuestion(q), const Place(part: '5', chapter: '53', section: '533'));
    final plain = await only(base);
    expect(placeOfQuestion(plain), const Place(part: '4', chapter: '41', section: '411'));
  });

  test('a question without find reads as before', () async {
    final q = await only(base);
    expect(q.find, isNull);
  });

  test('a find note survives JSON', () {
    const f = FindNote(keys: ['a'], why: 'w', notHere: '531', notHereWhy: 'n', index: 'i', place: '411');
    expect(FindNote.fromJson(f.toJson()), f);
  });
}
