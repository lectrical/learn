import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/engine/snapshot.dart';

import '../../../helpers/fixture_bank.dart';

void main() {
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
