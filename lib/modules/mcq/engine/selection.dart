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
    if (random) candidates.shuffle(rng ?? Random());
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
