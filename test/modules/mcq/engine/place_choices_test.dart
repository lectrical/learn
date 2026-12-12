import 'dart:math';

import 'package:bank_format/bank_format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/engine/place_choices.dart';

/// A bank with one question at each regulation in [regs], and [book] as its outline.
Bank placesBank(List<String> regs, {List<BookEntry> book = const []}) => Bank(
  meta: const BankMeta(id: 'p', title: 'P'),
  sections: const [SectionDef(id: 's', title: 'S', file: 's.yaml')],
  questionsBySection: {
    's': [
      for (final (i, r) in regs.indexed)
        Question(
          id: 'q-${i.toString().padLeft(8, '0')}',
          sectionId: 's',
          question: 'Q',
          answers: const [Answer(text: 'a', correct: true), Answer(text: 'b')],
          reference: 'BS 7671 Reg $r',
        ),
    ],
  },
  tests: const [],
  folder: 'banks/p',
  book: book,
);

const regs = ['411.3.3', '433.1.1', '434.5.1', '523.1', '533.1', '537.2.1', '461.1', '701.411.3.3'];

const outline = [
  BookEntry(id: '4', title: 'Protection for safety', children: [
    BookEntry(id: '43', title: 'Protection against overcurrent', children: [
      BookEntry(id: '433', title: 'Overload', confusedWith: ['533']),
    ]),
  ]),
  BookEntry(id: '5', title: 'Selection and erection', children: [
    BookEntry(id: '53', title: 'Switchgear', children: [BookEntry(id: '533', title: 'Overcurrent devices')]),
  ]),
];

void main() {
  final plain = placesBank(regs);
  final withOutline = placesBank(regs, book: outline);

  test('chapter choices put the confused chapter first', () {
    final step = chapterStep(withOutline, placeOf('Reg 433.1.1')!, Random(1))!;
    expect(step.correct, '43');
    expect(step.choices, containsAll(['43', '53']));
    expect(step.choices, hasLength(4));
  });

  test('without an outline, wrong chapters come from the same Part first', () {
    final step = chapterStep(plain, placeOf('Reg 411.3.3')!, Random(1))!;
    // Part 4 has only 41, 43 and 46, so the fourth comes from Part 5.
    expect(step.choices, containsAll(['41', '43', '46']));
    expect(step.choices.where((c) => !c.startsWith('4')).single, startsWith('5'));
  });

  test('section choices include confused sections from other chapters', () {
    final step = sectionStep(withOutline, placeOf('Reg 433.1.1')!, Random(2))!;
    expect(step.correct, '433');
    expect(step.choices, containsAll(['433', '533', '434']));
  });

  test('no section step when the place has no section', () {
    expect(sectionStep(plain, placeFromId('46')!, Random(1)), isNull);
    expect(sectionStep(plain, placeOf('Reg 701.411.3.3')!, Random(1)), isNull);
  });

  test('too few places gives no step', () {
    final one = placesBank(['411.3.3']);
    expect(chapterStep(one, placeOf('Reg 411.3.3')!, Random(1)), isNull);
    expect(sectionStep(one, placeOf('Reg 411.3.3')!, Random(1)), isNull);
  });

  test('choices are never repeated and always include the right one', () {
    for (var seed = 0; seed < 50; seed++) {
      for (final r in regs) {
        final place = placeOf('Reg $r')!;
        for (final step in [chapterStep(withOutline, place, Random(seed)), sectionStep(withOutline, place, Random(seed))]) {
          if (step == null) continue;
          expect(step.choices.toSet(), hasLength(step.choices.length), reason: '$r seed $seed');
          expect(step.choices, contains(step.correct));
          expect(step.choices.length, inInclusiveRange(2, 4));
        }
      }
    }
  });

  test('wrong places are only places the bank knows', () {
    final known = knownPlaces(plain);
    expect(known, containsAll(['41', '411', '43', '433', '53', '533', '701']));
    for (var seed = 0; seed < 20; seed++) {
      final step = chapterStep(plain, placeOf('Reg 537.2.1')!, Random(seed))!;
      expect(known, containsAll(step.choices));
    }
  });

  test('confusions work both ways', () {
    expect(confusionsOf(withOutline, '433'), {'533'});
    expect(confusionsOf(withOutline, '533'), {'433'});
    expect(confusionsOf(plain, '433'), isEmpty);
  });

  test('samePlace matches across levels', () {
    expect(samePlace('43', '433'), isTrue);
    expect(samePlace('433', '43'), isTrue);
    expect(samePlace('43', '533'), isFalse);
    expect(samePlace('4', '41'), isTrue);
  });

  test('placeLabel uses the outline title', () {
    expect(placeLabel(withOutline, '43'), 'Chapter 43 · Protection against overcurrent');
    expect(placeLabel(withOutline, '4'), 'Part 4 · Protection for safety');
    expect(placeLabel(plain, '533'), 'Section 533');
    expect(placeLabel(plain, '701'), 'Section 701');
  });

  test('a step survives JSON', () {
    const step = PlaceStep('43', ['41', '43', '53']);
    final again = PlaceStep.fromJson(step.toJson());
    expect(again.correct, '43');
    expect(again.choices, ['41', '43', '53']);
  });
}
