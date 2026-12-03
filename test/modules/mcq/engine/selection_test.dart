import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/engine/selection.dart';

import '../../../helpers/fixture_bank.dart';

void main() {
  test('overlapping requests never repeat', () async {
    final bank = await fixtureBank();
    final r = pickQuestions(bank, [
      SectionRequest(sectionId: 'part-4', sectionIds: bank.sectionAndDescendants('part-4'), count: 2),
      SectionRequest(sectionId: 'part-4-ads', sectionIds: bank.sectionAndDescendants('part-4-ads'), count: 2),
    ], rng: Random(1));
    final ids = r.picked.map((p) => p.question.id).toList();
    expect(ids.toSet().length, ids.length);
    // part-4 holds 3 questions in total, so the two requests (2 + 2) can't
    // both be filled: whatever the second one misses is reported.
    expect(ids.length, lessThanOrEqualTo(3));
    expect(r.shortfalls.single.sectionId, 'part-4-ads');
    expect(r.shortfalls.single.available, 4 - ids.length == 2 ? 0 : 1);
  });

  test('shortfall when fewer available', () {
    final bank = syntheticBank();
    final r = pickQuestions(bank, [SectionRequest(sectionId: 'b', sectionIds: {'b'}, count: 8)], rng: Random(1));
    expect(r.picked.length, 5);
    expect(r.shortfalls.single.sectionId, 'b');
    expect(r.shortfalls.single.requested, 8);
    expect(r.shortfalls.single.available, 5);
  });

  test('count null takes all and reports no shortfall', () {
    final bank = syntheticBank();
    final r = pickQuestions(bank, [SectionRequest(sectionIds: {'a', 'a-child', 'b'})], rng: Random(1));
    expect(r.picked.length, 15);
    expect(r.shortfalls, isEmpty);
  });

  test('picked sectionId: request section if given, else the question\'s own', () {
    final bank = syntheticBank();
    final mock = pickQuestions(bank, [SectionRequest(sectionId: 'a', sectionIds: {'a', 'a-child'}, count: 10)], rng: Random(1));
    expect(mock.picked.map((p) => p.sectionId).toSet(), {'a'});
    final practice = pickQuestions(bank, [SectionRequest(sectionIds: {'a', 'a-child'}, count: 10)], rng: Random(1));
    expect(practice.picked.map((p) => p.sectionId).toSet(), {'a', 'a-child'});
  });

  test('only: keeps to the given questions', () {
    final bank = syntheticBank();
    final only = {bank.questionsBySection['b']![2].id, bank.questionsBySection['a']![0].id};
    final r = pickQuestions(bank, [SectionRequest(sectionIds: {'a', 'a-child', 'b'})], only: only, rng: Random(1));
    expect(r.picked.map((p) => p.question.id).toSet(), only);
    final inB = pickQuestions(bank, [SectionRequest(sectionIds: {'b'}, count: 5)], only: only, rng: Random(1));
    expect(inB.picked.single.question.id, bank.questionsBySection['b']![2].id);
    expect(inB.shortfalls.single.available, 1);
  });

  test('only: an empty set picks nothing', () {
    final bank = syntheticBank();
    expect(pickQuestions(bank, [SectionRequest(sectionIds: {'b'})], only: const {}).picked, isEmpty);
  });

  test('ordered mode keeps bank order', () async {
    final bank = await fixtureBank();
    final r = pickQuestions(bank, [SectionRequest(sectionIds: {'part-4', 'part-4-ads', 'part-6'})], random: false);
    expect(r.picked.map((p) => p.question.id), bank.allQuestions.map((q) => q.id));
  });

  test('random mode shuffles but keeps every question', () {
    final bank = syntheticBank(perSection: 10);
    final r = pickQuestions(bank, [SectionRequest(sectionIds: {'b'})], rng: Random(3));
    final ids = r.picked.map((p) => p.question.id).toList();
    final ordered = bank.questionsBySection['b']!.map((q) => q.id).toList();
    expect(ids.toSet(), ordered.toSet());
    expect(ids, isNot(ordered));
  });
}
