import 'dart:math';

import 'package:bank_format/bank_format.dart';

/// Optional limits on which questions a session can use.
class QuestionFilter {
  const QuestionFilter({
    this.onlyUnanswered = false,
    this.onlyWrongLastTime = false,
    this.onlyBookmarked = false,
    this.difficulties = const {},
    this.tags = const {},
  });

  final bool onlyUnanswered;
  final bool onlyWrongLastTime;
  final bool onlyBookmarked;

  /// Empty means any difficulty.
  final Set<int> difficulties;

  /// Empty means any; otherwise a question needs at least one of these tags.
  final Set<String> tags;

  bool allows(Question q, LearnerHistory? history) {
    final h = history ?? LearnerHistory.empty;
    if (onlyUnanswered && h.answered.contains(q.id)) return false;
    if (onlyWrongLastTime && !h.wrongLastTime.contains(q.id)) return false;
    if (onlyBookmarked && !h.bookmarked.contains(q.id)) return false;
    if (difficulties.isNotEmpty && !difficulties.contains(q.difficulty)) return false;
    if (tags.isNotEmpty && !q.tags.any(tags.contains)) return false;
    return true;
  }
}

/// What the learner has done before, keyed by question id.
class LearnerHistory {
  const LearnerHistory({required this.answered, required this.wrongLastTime, required this.bookmarked});

  static const empty = LearnerHistory(answered: {}, wrongLastTime: {}, bookmarked: {});

  final Set<String> answered;
  final Set<String> wrongLastTime;
  final Set<String> bookmarked;
}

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
/// question is never picked twice. With [random] false, questions keep the
/// bank's order (sections depth-first, then file order).
PickResult pickQuestions(
  Bank bank,
  List<SectionRequest> requests, {
  QuestionFilter? filter,
  LearnerHistory? history,
  bool random = true,
  Random? rng,
}) {
  final used = <String>{};
  final picked = <Picked>[];
  final shortfalls = <Shortfall>[];
  final f = filter ?? const QuestionFilter();
  for (final req in requests) {
    final candidates = [
      for (final q in bank.allQuestions)
        if (req.sectionIds.contains(q.sectionId) && !used.contains(q.id) && f.allows(q, history)) q,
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
