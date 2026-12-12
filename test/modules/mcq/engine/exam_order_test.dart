import 'dart:math';

import 'package:bank_format/bank_format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/engine/exam_order.dart';
import 'package:lectrical_learn/modules/mcq/engine/selection.dart';

/// A bank with sections lo1 to lo5, each with [perSection] questions.
Bank examBank({int perSection = 6}) => Bank(
  meta: const BankMeta(id: 'e', title: 'E'),
  sections: [for (var s = 1; s <= 5; s++) SectionDef(id: 'lo$s', title: 'LO$s', file: 'lo$s.yaml')],
  questionsBySection: {
    for (var s = 1; s <= 5; s++)
      'lo$s': [
        for (var i = 0; i < perSection; i++)
          Question(
            id: 'q-$s-$i',
            sectionId: 'lo$s',
            question: 'Q',
            answers: const [Answer(text: 'a', correct: true), Answer(text: 'b')],
          ),
      ],
  },
  tests: const [],
  folder: 'banks/e',
);

void main() {
  final bank = examBank();
  // Picked in a jumbled order, as a random mock pick gives them.
  final picked = [for (final q in bank.allQuestions.toList().reversed) Picked(q, q.sectionId)];

  test('sections before mix_from stay in book order', () {
    final out = examOrder(bank, picked, 'lo4', Random(1));
    final head = out.take(18).map((p) => p.question.id).toList();
    expect(head, [for (var s = 1; s <= 3; s++) for (var i = 0; i < 6; i++) 'q-$s-$i']);
  });

  test('from mix_from on, sections are mixed', () {
    final out = examOrder(bank, picked, 'lo4', Random(1));
    final tail = out.skip(18).map((p) => p.sectionId).toList();
    expect(tail.toSet(), {'lo4', 'lo5'});
    // Not simply all of lo4 then all of lo5.
    expect(tail, isNot(['lo4', 'lo4', 'lo4', 'lo4', 'lo4', 'lo4', 'lo5', 'lo5', 'lo5', 'lo5', 'lo5', 'lo5']));
  });

  test('nothing is lost or repeated', () {
    final out = examOrder(bank, picked, 'lo4', Random(3));
    expect(out.length, picked.length);
    expect(out.map((p) => p.question.id).toSet(), picked.map((p) => p.question.id).toSet());
  });
}
