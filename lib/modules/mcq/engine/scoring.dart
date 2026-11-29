class SectionScore {
  const SectionScore(this.correct, this.total);

  final int correct;
  final int total;

  double get percent => total == 0 ? 0 : _round1(correct * 100 / total);
}

class Score {
  const Score({
    required this.correct,
    required this.total,
    required this.percent,
    required this.passed,
    required this.bySection,
    required this.hintsUsed,
  });

  final int correct;
  final int total;

  /// Rounded to 1 decimal place.
  final double percent;

  /// Null when there is no pass mark.
  final bool? passed;
  final Map<String?, SectionScore> bySection;
  final int hintsUsed;
}

typedef ScoreItem = ({bool? isCorrect, String? sectionId, bool hintUsed});

/// Scores a session. Unanswered questions (null) count as wrong, and the
/// pass mark is inclusive.
Score score(List<ScoreItem> items, {int? passMarkPercent}) {
  final correct = items.where((i) => i.isCorrect == true).length;
  final total = items.length;
  final percent = total == 0 ? 0.0 : _round1(correct * 100 / total);
  final sections = <String?, ({int correct, int total})>{};
  for (final i in items) {
    final s = sections[i.sectionId] ?? (correct: 0, total: 0);
    sections[i.sectionId] = (correct: s.correct + (i.isCorrect == true ? 1 : 0), total: s.total + 1);
  }
  return Score(
    correct: correct,
    total: total,
    percent: percent,
    passed: passMarkPercent == null ? null : percent >= passMarkPercent,
    bySection: {for (final e in sections.entries) e.key: SectionScore(e.value.correct, e.value.total)},
    hintsUsed: items.where((i) => i.hintUsed).length,
  );
}

double _round1(double v) => (v * 10).round() / 10;
