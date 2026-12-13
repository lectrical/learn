import 'package:bank_format/bank_format.dart';

import '../data/answer_log.dart';
import '../data/progress_db.dart';
import 'snapshot.dart';

/// A place in the book where a session went wrong: a chapter (a section in
/// Part 7, or a Part when that's all that's known), or Elsewhere.
class WrongPlace {
  const WrongPlace({required this.placeId, required this.indexes, required this.firstWrong, required this.tally});

  /// The chapter's id (`41`), or null for questions with no place.
  final String? placeId;

  /// Where its questions are in the session.
  final List<int> indexes;

  /// The first of them not answered right.
  final int firstWrong;

  /// How its questions went in the session.
  final AnswerTally tally;

  /// Wrong or not answered.
  int get wrong => tally.wrong + tally.notTried;
}

/// The places a session's questions sit in that had any wrong or unanswered,
/// most wrong first, then lowest % right, then in session order. Elsewhere
/// always comes last.
List<WrongPlace> wrongPlaces(List<SessionItem> items, List<QuestionSnapshot> snapshots) {
  final byPlace = <String?, List<int>>{};
  for (var i = 0; i < items.length; i++) {
    final id = snapshots[i].place;
    final p = id == null ? null : placeFromId(id);
    byPlace.putIfAbsent(p == null ? null : p.chapter ?? p.part, () => []).add(i);
  }
  final places = [
    for (final MapEntry(key: id, value: indexes) in byPlace.entries)
      WrongPlace(
        placeId: id,
        indexes: indexes,
        firstWrong: indexes.firstWhere((i) => items[i].isCorrect != true, orElse: () => -1),
        tally: AnswerTally.ofItems([for (final i in indexes) items[i]]),
      ),
  ].where((p) => p.wrong > 0).toList();
  places.sort((a, b) {
    if ((a.placeId == null) != (b.placeId == null)) return a.placeId == null ? 1 : -1;
    final byWrong = b.wrong.compareTo(a.wrong);
    if (byWrong != 0) return byWrong;
    final byRight = a.tally.percentRight.compareTo(b.tally.percentRight);
    return byRight != 0 ? byRight : a.firstWrong.compareTo(b.firstWrong);
  });
  return places;
}
