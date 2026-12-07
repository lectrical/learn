import 'dart:math';

import 'package:bank_format/bank_format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/engine/selection.dart';

import '../../../helpers/fixture_bank.dart';

/// A bank with one question per entry of [sections] (section id → topic ids, one per question),
/// the topics [weights], and top-level [shares].
Bank weightedBank(
  Map<String, List<String?>> sections, {
  Map<String, int?> weights = const {},
  Map<String, int> shares = const {},
}) {
  return Bank(
    meta: const BankMeta(id: 'w', title: 'W'),
    sections: [for (final id in sections.keys) SectionDef(id: id, title: id, file: '$id.yaml', share: shares[id])],
    questionsBySection: {
      for (final MapEntry(key: id, value: topics) in sections.entries)
        id: [
          for (final (i, topic) in topics.indexed)
            Question(
              id: 'q-$id-$i',
              sectionId: id,
              question: 'Q',
              answers: const [
                Answer(text: 'right', correct: true),
                Answer(text: 'wrong'),
              ],
              tags: [?topic],
            ),
        ],
    },
    tests: const [],
    folder: 'banks/w',
    topics: [for (final MapEntry(key: id, value: w) in weights.entries) TagDef(id: id, title: id, weight: w)],
  );
}

/// How often each question comes first in [runs] picks of one question from all of [bank].
Map<String, int> firstPicks(Bank bank, {int runs = 10000}) {
  final rng = Random(1);
  final ids = bank.flatSections.map((s) => s.id).toSet();
  final counts = <String, int>{};
  for (var i = 0; i < runs; i++) {
    final id = pickQuestions(bank, [SectionRequest(sectionIds: ids, count: 1)], rng: rng).picked.single.question.id;
    counts[id] = (counts[id] ?? 0) + 1;
  }
  return counts;
}

/// The share of [counts] whose question id starts with [prefix].
double shareOf(Map<String, int> counts, String prefix) {
  final total = counts.values.fold(0, (a, b) => a + b);
  final hits = counts.entries.where((e) => e.key.startsWith(prefix)).fold(0, (a, e) => a + e.value);
  return hits / total;
}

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
    final r = pickQuestions(bank, [
      SectionRequest(sectionId: 'b', sectionIds: {'b'}, count: 8),
    ], rng: Random(1));
    expect(r.picked.length, 5);
    expect(r.shortfalls.single.sectionId, 'b');
    expect(r.shortfalls.single.requested, 8);
    expect(r.shortfalls.single.available, 5);
  });

  test('count null takes all and reports no shortfall', () {
    final bank = syntheticBank();
    final r = pickQuestions(bank, [
      SectionRequest(sectionIds: {'a', 'a-child', 'b'}),
    ], rng: Random(1));
    expect(r.picked.length, 15);
    expect(r.shortfalls, isEmpty);
  });

  test('picked sectionId: request section if given, else the question\'s own', () {
    final bank = syntheticBank();
    final mock = pickQuestions(bank, [
      SectionRequest(sectionId: 'a', sectionIds: {'a', 'a-child'}, count: 10),
    ], rng: Random(1));
    expect(mock.picked.map((p) => p.sectionId).toSet(), {'a'});
    final practice = pickQuestions(bank, [
      SectionRequest(sectionIds: {'a', 'a-child'}, count: 10),
    ], rng: Random(1));
    expect(practice.picked.map((p) => p.sectionId).toSet(), {'a', 'a-child'});
  });

  test('only: keeps to the given questions', () {
    final bank = syntheticBank();
    final only = {bank.questionsBySection['b']![2].id, bank.questionsBySection['a']![0].id};
    final r = pickQuestions(
      bank,
      [
        SectionRequest(sectionIds: {'a', 'a-child', 'b'}),
      ],
      only: only,
      rng: Random(1),
    );
    expect(r.picked.map((p) => p.question.id).toSet(), only);
    final inB = pickQuestions(
      bank,
      [
        SectionRequest(sectionIds: {'b'}, count: 5),
      ],
      only: only,
      rng: Random(1),
    );
    expect(inB.picked.single.question.id, bank.questionsBySection['b']![2].id);
    expect(inB.shortfalls.single.available, 1);
  });

  test('only: an empty set picks nothing', () {
    final bank = syntheticBank();
    expect(
      pickQuestions(bank, [
        SectionRequest(sectionIds: {'b'}),
      ], only: const {}).picked,
      isEmpty,
    );
  });

  test('ordered mode keeps bank order', () async {
    final bank = await fixtureBank();
    final r = pickQuestions(bank, [
      SectionRequest(sectionIds: {'part-4', 'part-4-ads', 'part-6'}),
    ], random: false);
    expect(r.picked.map((p) => p.question.id), bank.allQuestions.map((q) => q.id));
  });

  test('random mode shuffles but keeps every question', () {
    final bank = syntheticBank(perSection: 10);
    final r = pickQuestions(bank, [
      SectionRequest(sectionIds: {'b'}),
    ], rng: Random(3));
    final ids = r.picked.map((p) => p.question.id).toList();
    final ordered = bank.questionsBySection['b']!.map((q) => q.id).toList();
    expect(ids.toSet(), ordered.toSet());
    expect(ids, isNot(ordered));
  });

  group('topic weights and shares', () {
    test('with no topic weights or shares, picking is an ordinary shuffle', () {
      final bank = syntheticBank();
      final ids = {'a', 'a-child', 'b'};
      final picked = pickQuestions(bank, [SectionRequest(sectionIds: ids)], rng: Random(7)).picked;
      final shuffled = bank.allQuestions.toList()..shuffle(Random(7));
      expect(picked.map((p) => p.question.id), shuffled.map((q) => q.id));
    });

    test('a weight-5 topic comes up about five times as often as a weight-1 topic', () {
      final bank = weightedBank(
        {
          's': ['high', 'low'],
        },
        weights: {'high': 5, 'low': 1},
      );
      final counts = firstPicks(bank);
      final ratio = counts['q-s-0']! / counts['q-s-1']!;
      expect(ratio, inInclusiveRange(4, 6));
    });

    test('a topic with few questions still comes up by its weight', () {
      final bank = weightedBank(
        {
          's': ['few', for (var i = 0; i < 20; i++) 'many'],
        },
        weights: {'few': 5, 'many': 5},
      );
      expect(firstPicks(bank)['q-s-0']! / 10000, inInclusiveRange(0.45, 0.55));
    });

    test('a bank whose topics have no weights picks every question equally', () {
      final bank = weightedBank(
        {
          's': ['few', for (var i = 0; i < 20; i++) 'many'],
        },
        weights: {'few': null, 'many': null},
      );
      expect((firstPicks(bank)['q-s-0'] ?? 0) / 10000, lessThan(0.1));
    });

    test('untagged questions form one group of weight 3', () {
      final bank = weightedBank(
        {
          's': ['high', null, null, null],
        },
        weights: {'high': 3},
      );
      expect(firstPicks(bank)['q-s-0']! / 10000, inInclusiveRange(0.45, 0.55));
    });

    test('practice follows section shares, however many questions each section has', () {
      final bank = weightedBank(
        {
          'a': [null],
          'b': [for (var i = 0; i < 30; i++) null],
        },
        shares: {'a': 75, 'b': 25},
      );
      expect(shareOf(firstPicks(bank), 'q-a-'), inInclusiveRange(0.70, 0.80));
    });

    test('a section with a share but no candidates leaves the count to the others', () {
      final bank = weightedBank(
        {
          'a': [null, null],
          'b': [null, null, null],
        },
        shares: {'a': 90, 'b': 10},
      );
      final only = {'q-b-0', 'q-b-1', 'q-b-2'};
      final r = pickQuestions(
        bank,
        [
          SectionRequest(sectionIds: {'a', 'b'}, count: 3),
        ],
        only: only,
        rng: Random(1),
      );
      expect(r.picked.map((p) => p.question.id).toSet(), only);
      expect(r.shortfalls, isEmpty);
    });

    test('bank order ignores weights', () {
      final bank = weightedBank(
        {
          'a': ['low', 'high'],
          'b': ['high'],
        },
        weights: {'low': 1, 'high': 5},
        shares: {'a': 10, 'b': 90},
      );
      final r = pickQuestions(bank, [
        SectionRequest(sectionIds: {'a', 'b'}),
      ], random: false);
      expect(r.picked.map((p) => p.question.id), ['q-a-0', 'q-a-1', 'q-b-0']);
    });

    test('a mock template section draws by topic weight within it', () {
      final bank = weightedBank(
        {
          's': ['high', 'low', 'low', 'low'],
        },
        weights: {'high': 5, 'low': 1},
      );
      final rng = Random(1);
      var high = 0;
      for (var i = 0; i < 10000; i++) {
        final r = pickQuestions(bank, [
          SectionRequest(sectionId: 's', sectionIds: {'s'}, count: 1),
        ], rng: rng);
        if (r.picked.single.question.id == 'q-s-0') high++;
      }
      expect(high / 10000, inInclusiveRange(0.78, 0.88));
    });
  });
}
