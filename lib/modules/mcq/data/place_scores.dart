import 'package:bank_format/bank_format.dart';

import '../engine/place_choices.dart';
import 'answer_log.dart';

/// How often the learner picked right between places that get confused, such
/// as Chapter 43 and Section 533.
class OverlapScore {
  const OverlapScore({required this.places, required this.right, required this.total});

  final List<String> places;
  final int right;
  final int total;
}

/// How often the learner picked the right chapter, by the chapter that was right.
class ChapterScore {
  const ChapterScore({required this.chapter, required this.right, required this.total});

  final String chapter;
  final int right;
  final int total;
}

/// One score for each group of confused places in [bank]'s outline (an entry
/// and the places it is confused with), weakest first. A pick counts towards a
/// group when its right place is in the group and another of the group was
/// offered beside it. Groups the learner hasn't met are left out.
List<OverlapScore> overlapScores(Bank bank, AnswerLog log) {
  final groups = <List<String>>[];
  void walk(List<BookEntry> entries) {
    for (final e in entries) {
      if (e.confusedWith.isNotEmpty) {
        final group = [e.id, ...e.confusedWith];
        final key = {...group};
        if (!groups.any((g) => g.length == key.length && key.containsAll(g))) groups.add(group);
      }
      walk(e.children);
    }
  }

  walk(bank.book);
  final picks = [
    for (final a in log.answers) ...[?a.chapterPick, ?a.sectionPick],
  ];
  final out = <OverlapScore>[];
  for (final group in groups) {
    var right = 0, total = 0;
    for (final p in picks) {
      final member = group.where((m) => samePlace(m, p.correct)).firstOrNull;
      if (member == null) continue;
      final others = group.where((m) => m != member);
      if (!p.offered.any((o) => o != p.correct && others.any((m) => samePlace(m, o)))) continue;
      total++;
      if (p.right) right++;
    }
    if (total > 0) out.add(OverlapScore(places: group, right: right, total: total));
  }
  return out..sort(_weakestFirst((s) => (s.right, s.total)));
}

/// Chapter picks by the chapter that was right, weakest first.
List<ChapterScore> chapterScores(AnswerLog log) {
  final right = <String, int>{}, total = <String, int>{};
  for (final a in log.answers) {
    final p = a.chapterPick;
    if (p == null) continue;
    total[p.correct] = (total[p.correct] ?? 0) + 1;
    if (p.right) right[p.correct] = (right[p.correct] ?? 0) + 1;
  }
  return [
    for (final c in total.keys) ChapterScore(chapter: c, right: right[c] ?? 0, total: total[c]!),
  ]..sort(_weakestFirst((s) => (s.right, s.total)));
}

/// Lowest share right first; on a tie, the one met more often first.
int Function(T, T) _weakestFirst<T>((int, int) Function(T) of) => (a, b) {
  final (ar, at) = of(a);
  final (br, bt) = of(b);
  final byShare = (ar * bt).compareTo(br * at);
  return byShare != 0 ? byShare : bt.compareTo(at);
};
