import 'dart:math';

import 'package:bank_format/bank_format.dart';

/// Questions wanted from some sections. [sectionIds] is already expanded to
/// include child sections. [count] null means all of them.
class SectionRequest {
  const SectionRequest({this.sectionId, required this.sectionIds, this.count});

  /// The section results are grouped under (a mock test template section),
  /// or null to group each question under its own section (practice).
  final String? sectionId;
  final Set<String> sectionIds;
  final int? count;
}

class Picked {
  const Picked(this.question, this.sectionId);

  final Question question;
  final String? sectionId;
}

class Shortfall {
  const Shortfall({required this.sectionId, required this.requested, required this.available});

  final String? sectionId;
  final int requested;
  final int available;
}

class PickResult {
  const PickResult(this.picked, this.shortfalls);

  final List<Picked> picked;
  final List<Shortfall> shortfalls;
}

/// Picks questions for a session. Requests are handled in order and a
/// question is never picked twice. With [only], no other questions are used.
/// With [random] false, questions keep the
/// bank's order (sections depth-first, then file order).
///
/// With [random] true, topics come up by their weight and, when every top-level section has
/// one, sections by their share (see [chances]). A bank with neither is simply shuffled.
PickResult pickQuestions(
  Bank bank,
  List<SectionRequest> requests, {
  Set<String>? only,
  bool random = true,
  Random? rng,
}) {
  final used = <String>{};
  final picked = <Picked>[];
  final shortfalls = <Shortfall>[];
  for (final req in requests) {
    final candidates = [
      for (final q in bank.allQuestions)
        if (req.sectionIds.contains(q.sectionId) && !used.contains(q.id) && (only?.contains(q.id) ?? true)) q,
    ];
    if (random) _order(bank, candidates, rng ?? Random());
    final count = req.count;
    if (count != null && candidates.length < count) {
      shortfalls.add(Shortfall(sectionId: req.sectionId, requested: count, available: candidates.length));
    }
    for (final q in count == null ? candidates : candidates.take(count)) {
      used.add(q.id);
      picked.add(Picked(q, req.sectionId ?? q.sectionId));
    }
  }
  return PickResult(picked, shortfalls);
}

/// Puts [candidates] in random order, weighted by [chances] when the bank has topic weights or
/// shares: each question gets the key u^(1/chance), highest first.
void _order(Bank bank, List<Question> candidates, Random rng) {
  final weights = chances(bank, candidates);
  if (weights == null) {
    candidates.shuffle(rng);
    return;
  }
  final keys = {for (final q in candidates) q.id: pow(rng.nextDouble(), 1 / weights[q.id]!)};
  candidates.sort((a, b) => keys[b.id]!.compareTo(keys[a.id]!));
}

/// How likely each of [candidates] is to come up, by question id, or null when every question
/// is equally likely (the bank has no topic weights and the sections no shares).
///
/// Candidates are pooled by top-level section when every one of those sections has a share,
/// otherwise all in one pool. Within a pool they are grouped by topic, when the bank has topic
/// weights. A question's chance is its pool's share × its group's weight ÷ the pool's total
/// weight ÷ the questions in its group: so a topic comes up by its weight however many
/// questions it holds, and a section by its share.
Map<String, double>? chances(Bank bank, List<Question> candidates) {
  final tops = {for (final q in candidates) q.id: bank.topSectionOf(q.sectionId)};
  final shares = {for (final s in bank.sections) s.id: s.share};
  final byShare = tops.values.isNotEmpty && tops.values.every((t) => shares[t] != null);
  if (!byShare && !bank.hasTopicWeights) return null;

  // pool → group → questions. A question's group is its highest-weighted topic tag.
  final pools = <String, Map<String, List<Question>>>{};
  for (final q in candidates) {
    final pool = byShare ? tops[q.id]! : '';
    final group = bank.hasTopicWeights ? _groupOf(bank, q) : '';
    ((pools[pool] ??= {})[group] ??= []).add(q);
  }

  final out = <String, double>{};
  pools.forEach((pool, groups) {
    final factor = byShare ? shares[pool]!.toDouble() : 1.0;
    double weightOf(List<Question> group) => bank.topicWeightOf(group.first).toDouble();
    final total = groups.values.fold(0.0, (sum, g) => sum + weightOf(g));
    for (final group in groups.values) {
      for (final q in group) {
        out[q.id] = factor * weightOf(group) / total / group.length;
      }
    }
  });
  return out;
}

/// The topic tag that sets [q]'s weight (the first of the highest), or '' when it has none.
String _groupOf(Bank bank, Question q) {
  var best = '';
  var bestWeight = 0;
  for (final tag in q.tags) {
    final topic = bank.tagById(tag);
    if (topic == null || bank.skills.any((s) => s.id == tag)) continue;
    final weight = bank.topicWeightOf(q.copyWith(tags: [tag]));
    if (weight > bestWeight) {
      best = tag;
      bestWeight = weight;
    }
  }
  return best;
}
