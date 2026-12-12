import 'dart:math';

import 'package:bank_format/bank_format.dart';

import 'selection.dart';

/// Orders a mock test like the real exam: questions from sections before
/// [mixFrom] come first, in book order (sections in the bank's order, then
/// file order); the rest follow, shuffled together.
List<Picked> examOrder(Bank bank, List<Picked> picked, String mixFrom, Random rng) {
  final sectionIds = [for (final s in bank.flatSections) s.id];
  final position = {for (final (i, q) in bank.allQuestions.indexed) q.id: i};
  final mixAt = sectionIds.indexOf(mixFrom);
  bool mixed(Picked p) => mixAt >= 0 && sectionIds.indexOf(p.sectionId ?? p.question.sectionId) >= mixAt;
  final inOrder = [for (final p in picked) if (!mixed(p)) p]
    ..sort((a, b) => (position[a.question.id] ?? 0).compareTo(position[b.question.id] ?? 0));
  final rest = [for (final p in picked) if (mixed(p)) p]..shuffle(rng);
  return [...inOrder, ...rest];
}
