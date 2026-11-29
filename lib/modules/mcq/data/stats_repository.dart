import 'package:bank_format/bank_format.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'progress_db.dart';

class SectionStat {
  const SectionStat({required this.sectionId, required this.title, required this.correct, required this.answered});

  final String sectionId;
  final String title;
  final int correct;

  /// Answers given to this section's questions (every sitting counts).
  final int answered;

  double get percent => answered == 0 ? 0 : correct * 100 / answered;
}

class BankStats {
  const BankStats({
    required this.total,
    required this.seen,
    required this.everCorrect,
    required this.sections,
    required this.weakest,
  });

  /// Questions currently in the bank.
  final int total;

  /// Of those, how many have been answered at least once.
  final int seen;

  /// Of those, how many have been answered correctly at least once.
  final int everCorrect;
  final List<SectionStat> sections;

  /// Up to 3 sections with at least 5 answers, lowest accuracy first.
  final List<SectionStat> weakest;

  double get coverage => total == 0 ? 0 : everCorrect / total;
}

/// Progress figures from finished sessions. Only questions that are still in
/// the bank count, grouped by the section each question is in now.
class StatsRepository {
  StatsRepository(this._db);

  final ProgressDb _db;

  static const weakestMinAnswers = 5;

  Future<BankStats> forBank(Bank bank) async {
    final rows = await (_db.select(_db.sessionItems).join([
      innerJoin(_db.sessions, _db.sessions.id.equalsExp(_db.sessionItems.sessionId)),
    ])
          ..where(_db.sessions.bankId.equals(bank.meta.id) & _db.sessions.status.equals('finished')))
        .get();

    final sectionOf = {for (final q in bank.allQuestions) q.id: q.sectionId};
    final seen = <String>{};
    final everCorrect = <String>{};
    final correctBySection = <String, int>{};
    final answeredBySection = <String, int>{};
    for (final row in rows) {
      final item = row.readTable(_db.sessionItems);
      final section = sectionOf[item.questionId];
      if (section == null || item.chosenIndex == null) continue;
      seen.add(item.questionId);
      answeredBySection[section] = (answeredBySection[section] ?? 0) + 1;
      if (item.isCorrect == true) {
        everCorrect.add(item.questionId);
        correctBySection[section] = (correctBySection[section] ?? 0) + 1;
      }
    }

    final sections = [
      for (final s in bank.flatSections)
        SectionStat(
          sectionId: s.id,
          title: s.title,
          correct: correctBySection[s.id] ?? 0,
          answered: answeredBySection[s.id] ?? 0,
        ),
    ];
    final weakest = sections.where((s) => s.answered >= weakestMinAnswers).toList()
      ..sort((a, b) {
        final byPercent = a.percent.compareTo(b.percent);
        return byPercent != 0 ? byPercent : a.title.compareTo(b.title);
      });
    return BankStats(
      total: sectionOf.length,
      seen: seen.length,
      everCorrect: everCorrect.length,
      sections: sections,
      weakest: weakest.take(3).toList(),
    );
  }
}

final statsRepositoryProvider = Provider<StatsRepository>((ref) => StatsRepository(ref.watch(progressDbProvider)));
