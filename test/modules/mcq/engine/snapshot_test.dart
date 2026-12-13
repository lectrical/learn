import 'dart:math';

import 'package:bank_format/bank_format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/engine/place_choices.dart';
import 'package:lectrical_learn/modules/mcq/engine/snapshot.dart';

import '../../../helpers/fixture_bank.dart';

/// A bank with questions in Chapters 41, 43, 46 and 53, each with a find note.
Bank placedBank() => Bank(
  meta: const BankMeta(id: 'p', title: 'P'),
  sections: const [SectionDef(id: 's', title: 'S', file: 's.yaml')],
  questionsBySection: {
    's': [
      for (final (i, r) in ['411.3.3', '433.1', '434.1', '461.1', '533.1'].indexed)
        Question(
          id: 'q-0000000$i',
          sectionId: 's',
          question: 'Q about outdoors',
          answers: const [Answer(text: 'a', correct: true), Answer(text: 'b')],
          reference: 'BS 7671 Reg $r',
          find: const FindNote(keys: ['outdoors'], why: 'w'),
        ),
    ],
  },
  tests: const [],
  folder: 'banks/p',
);

void main() {
  test('an old snapshot reads with no place or steps', () {
    final s = QuestionSnapshot.fromJson({
      'bankId': 'b',
      'questionId': 'q-1',
      'sectionId': 's',
      'question': 'Q',
      'answers': ['a', 'b'],
      'correctIndex': 0,
    });
    expect((s.place, s.find, s.chapterStep, s.sectionStep), (null, null, null, null));
  });

  test('steps are saved and read back', () {
    final bank = placedBank();
    final q = bank.allQuestions.first;
    final s = snapshotOf('p', q, Random(1), bank: bank, drill: PlaceDrill.chapterAndSection);
    expect(s.place, '411');
    expect(s.find, q.find);
    expect(s.chapterStep!.correct, '41');
    expect(s.sectionStep!.correct, '411');
    final again = QuestionSnapshot.fromJson(s.toJson());
    expect(again.chapterStep!.choices, s.chapterStep!.choices);
    expect(again.sectionStep!.choices, s.sectionStep!.choices);
    expect(again.find, q.find);
    expect(again.place, '411');
  });

  test('no steps when the drill is off, and no section step for chapter only', () {
    final bank = placedBank();
    final q = bank.allQuestions.first;
    final off = snapshotOf('p', q, Random(1), bank: bank);
    expect((off.chapterStep, off.sectionStep), (null, null));
    expect(off.place, '411');
    final chapter = snapshotOf('p', q, Random(1), bank: bank, drill: PlaceDrill.chapter);
    expect(chapter.chapterStep, isNotNull);
    expect(chapter.sectionStep, isNull);
  });

  test('answers stay in the bank order unless shuffling is asked for', () async {
    final bank = await fixtureBank();
    final q = bank.questionById('q-7f3a2c9e')!;
    for (var seed = 0; seed < 10; seed++) {
      final s = snapshotOf('bs7671', q, Random(seed));
      expect(s.answers, q.answers.map((a) => a.text).toList());
      expect(s.correctIndex, q.answers.indexWhere((a) => a.correct));
    }
  });

  test('keepOrder keeps answers in place even when shuffling', () async {
    final bank = await fixtureBank();
    final q = bank.questionById('q-1b2c3d4e')!;
    for (var seed = 0; seed < 10; seed++) {
      final s = snapshotOf('bs7671', q, Random(seed), shuffle: true);
      expect(s.answers, q.answers.map((a) => a.text).toList());
      expect(s.correctIndex, 2);
    }
  });

  test('shuffle keeps every answer and tracks the correct one', () async {
    final bank = await fixtureBank();
    final q = bank.questionById('q-7f3a2c9e')!;
    final orders = <String>{};
    for (var seed = 0; seed < 20; seed++) {
      final s = snapshotOf('bs7671', q, Random(seed), shuffle: true);
      expect(s.answers.toSet(), {'0.2 s', '0.4 s', '1 s', '5 s'});
      expect(s.answers[s.correctIndex], '0.4 s');
      orders.add(s.answers.join('|'));
    }
    expect(orders.length, greaterThan(1));
  });

  test('snapshot json round trip', () async {
    final bank = await fixtureBank();
    final s = snapshotOf('bs7671', bank.questionById('q-7f3a2c9e')!, Random(1));
    expect(QuestionSnapshot.fromJson(s.toJson()), s);
    expect(s.bankId, 'bs7671');
    expect(s.sectionId, 'part-4-ads');
    expect(s.image, 'images/table-41-1.png');
    expect(s.hint, 'Look at Table 41.1.');
    expect(s.reference, 'Reg 411.3.2.2, Table 41.1');
  });

  test('a snapshot keeps the further learning links, in order', () async {
    final bank = await fixtureBank();
    final q = bank.questionById('q-7f3a2c9e')!;
    final s = snapshotOf('bs7671', q, Random(1));
    expect(s.further, q.further);
    expect(s.further, hasLength(2));
    expect(QuestionSnapshot.fromJson(s.toJson()).further, q.further);
  });

  test('a saved snapshot without links reads as none', () async {
    final bank = await fixtureBank();
    final json = snapshotOf('bs7671', bank.questionById('q-7f3a2c9e')!, Random(1)).toJson()..remove('further');
    expect(QuestionSnapshot.fromJson(json).further, isEmpty);
  });
}
