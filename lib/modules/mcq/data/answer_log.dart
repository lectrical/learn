import 'dart:convert';

import 'package:bank_format/bank_format.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../engine/place_choices.dart';
import '../engine/snapshot.dart';
import 'progress_db.dart';
import 'session_repository.dart';

/// A "Which chapter?" or "Which section?" pick: what was chosen, what was
/// right, and what was offered.
class PlacePick {
  const PlacePick({required this.chosen, required this.correct, required this.offered});

  final String chosen;
  final String correct;
  final List<String> offered;

  bool get right => chosen == correct;
}

/// One answer the learner gave, marked against the bank as it is now.
class LoggedAnswer {
  const LoggedAnswer({
    required this.questionId,
    required this.sessionId,
    required this.mode,
    required this.chosenText,
    required this.correct,
    required this.at,
    this.hintUsed = false,
    this.timeMs,
    this.firstText,
    this.chapterPick,
    this.sectionPick,
    this.hintSteps = 0,
  });

  final String questionId;
  final String sessionId;
  final SessionMode mode;
  final String chosenText;
  final bool correct;
  final DateTime at;
  final bool hintUsed;

  /// How long it took. Only practice answers of up to 5 minutes have one: a
  /// mock test only saves the last visit to a question.
  final int? timeMs;

  /// The first answer picked in a mock test, when known. It differs from
  /// [chosenText] if the learner changed their mind.
  final String? firstText;

  /// The place picks made before answering, when practice asked for them.
  final PlacePick? chapterPick;
  final PlacePick? sectionPick;

  /// How many steps of the "Where to look" hint were shown.
  final int hintSteps;
}

/// Every answer the learner gave to a bank's questions, oldest first. Every
/// score, label and stats tag in the app comes from this.
class AnswerLog {
  AnswerLog(this.answers) {
    for (final a in answers) {
      _byQuestion.putIfAbsent(a.questionId, () => []).add(a);
    }
  }

  final List<LoggedAnswer> answers;
  final _byQuestion = <String, List<LoggedAnswer>>{};

  /// The answers to one question, oldest first.
  List<LoggedAnswer> forQuestion(String questionId) => _byQuestion[questionId] ?? const [];

  /// The answers to any of [ids], oldest first.
  List<LoggedAnswer> forQuestions(Set<String> ids) => [
    for (final a in answers)
      if (ids.contains(a.questionId)) a,
  ];

  /// How [ids] stand: each question counted once, by its latest answer.
  AnswerTally tally(Set<String> ids) {
    var right = 0, wrong = 0;
    for (final id in ids) {
      final latest = _byQuestion[id]?.last;
      if (latest == null) continue;
      latest.correct ? right++ : wrong++;
    }
    return AnswerTally(right: right, wrong: wrong, notTried: ids.length - right - wrong);
  }
}

/// What the answer ring shows: how many questions were right last time,
/// wrong last time, and not tried.
class AnswerTally {
  const AnswerTally({required this.right, required this.wrong, required this.notTried});

  /// One session's own answers: right, wrong, and not answered.
  factory AnswerTally.ofItems(Iterable<SessionItem> items) {
    var right = 0, wrong = 0, notTried = 0;
    for (final i in items) {
      if (i.chosenIndex == null) {
        notTried++;
      } else if (i.isCorrect == true) {
        right++;
      } else {
        wrong++;
      }
    }
    return AnswerTally(right: right, wrong: wrong, notTried: notTried);
  }

  final int right;
  final int wrong;
  final int notTried;

  int get total => right + wrong + notTried;

  bool get tried => right + wrong > 0;

  /// Out of every question, rounded down so it never flatters.
  int get percentRight => total == 0 ? 0 : right * 100 ~/ total;

  /// "130 right · 50 wrong · 525 not tried". The last part only when there are any.
  String words({String notTried = 'not tried'}) =>
      ['$right right', '$wrong wrong', if (this.notTried > 0) '${this.notTried} $notTried'].join(' · ');

  /// A bank or place in words, the same everywhere: "Not started · 40 questions"
  /// before any answer, then [words].
  String get summary => tried ? words() : 'Not started · ${total == 1 ? '1 question' : '$total questions'}';

  /// What a screen reader says for the ring.
  String get spoken => tried
      ? '$percentRight% right: ${words().replaceAll(' · ', ', ')}'
      : 'Not tried yet: ${total == 1 ? '1 question' : '$total questions'}';
}

PlacePick? _pick(String? chosen, PlaceStep? step) =>
    chosen == null || step == null ? null : PlacePick(chosen: chosen, correct: step.correct, offered: step.choices);

/// Reads the saved answers.
class AnswerLogRepository {
  AnswerLogRepository(this._db);

  final ProgressDb _db;

  static const longestTimeMs = 5 * 60 * 1000;

  /// The answers to [bank]'s questions from finished sessions, and from
  /// unfinished practice (where an answer can't change). Unfinished mock tests
  /// and blank answers don't count.
  Future<AnswerLog> forBank(Bank bank) async {
    final rows =
        await (_db.select(_db.sessionItems).join([
              innerJoin(_db.sessions, _db.sessions.id.equalsExp(_db.sessionItems.sessionId)),
            ])..where(
              _db.sessions.bankId.equals(bank.meta.id) &
                  _db.sessionItems.chosenIndex.isNotNull() &
                  (_db.sessions.status.equals('finished') | _db.sessions.mode.equals(SessionMode.practice.name)),
            ))
            .get();
    final questions = {for (final q in bank.allQuestions) q.id: q};
    final found = <(LoggedAnswer, int)>[];
    for (final row in rows) {
      final item = row.readTable(_db.sessionItems);
      final question = questions[item.questionId];
      if (question == null) continue;
      final answer = _logged(question, item, row.readTable(_db.sessions));
      if (answer != null) found.add((answer, item.position));
    }
    found.sort((a, b) {
      final byTime = a.$1.at.compareTo(b.$1.at);
      return byTime != 0 ? byTime : a.$2.compareTo(b.$2);
    });
    return AnswerLog([for (final (a, _) in found) a]);
  }

  /// The answer in [item], or null when it can't be marked because the answer
  /// picked is no longer (or not clearly) one of the question's answers.
  LoggedAnswer? _logged(Question question, SessionItem item, Session session) {
    final snapshot = QuestionSnapshot.fromJson(jsonDecode(item.snapshotJson) as Map<String, Object?>);
    String? textAt(int? index) =>
        index == null || index < 0 || index >= snapshot.answers.length ? null : snapshot.answers[index];
    final chosen = textAt(item.chosenIndex);
    final matches = [
      for (final a in question.answers)
        if (a.text == chosen) a,
    ];
    if (chosen == null || matches.length != 1) return null;
    final mode = SessionMode.values.byName(session.mode);
    final timed = mode == SessionMode.practice && item.timeMs > 0 && item.timeMs <= longestTimeMs;
    return LoggedAnswer(
      questionId: question.id,
      sessionId: session.id,
      mode: mode,
      chosenText: chosen,
      correct: matches.single.correct,
      at: item.answeredAt ?? session.finishedAt ?? session.createdAt,
      hintUsed: item.hintUsed,
      timeMs: timed ? item.timeMs : null,
      firstText: mode == SessionMode.mock ? textAt(item.firstChosenIndex) : null,
      chapterPick: _pick(item.chapterChoice, snapshot.chapterStep),
      sectionPick: _pick(item.sectionChoice, snapshot.sectionStep),
      hintSteps: item.hintSteps,
    );
  }
}

final answerLogRepositoryProvider = Provider<AnswerLogRepository>(
  (ref) => AnswerLogRepository(ref.watch(progressDbProvider)),
);
