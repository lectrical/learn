import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/data/progress_db.dart';
import 'package:lectrical_learn/modules/mcq/engine/snapshot.dart';
import 'package:lectrical_learn/modules/mcq/engine/wrong_places.dart';

/// One question at [place]: r = right, w = wrong, - = not answered.
(SessionItem, QuestionSnapshot) q(int position, String? place, String mark) => (
  SessionItem(
    id: 'i$position',
    sessionId: 's',
    position: position,
    questionId: 'q$position',
    snapshotJson: '{}',
    chosenIndex: mark == '-' ? null : (mark == 'r' ? 0 : 1),
    isCorrect: mark == '-' ? null : mark == 'r',
    flagged: false,
    hintUsed: false,
    timeMs: 0,
    keysChecked: false,
    hintSteps: 0,
  ),
  QuestionSnapshot(
    bankId: 'b',
    questionId: 'q$position',
    sectionId: 's',
    question: 'Question $position',
    answers: const ['right', 'wrong'],
    correctIndex: 0,
    place: place,
  ),
);

List<WrongPlace> of(List<(SessionItem, QuestionSnapshot)> qs) =>
    wrongPlaces([for (final x in qs) x.$1], [for (final x in qs) x.$2]);

void main() {
  test('groups by chapter, worst first', () {
    final places = of([q(0, '411', 'w'), q(1, '415', 'r'), q(2, '433', 'w'), q(3, '433', 'w'), q(4, '41', 'w')]);
    // Two wrong each: Chapter 43 has none right, so it comes first.
    expect(places.map((p) => (p.placeId, p.wrong)), [('43', 2), ('41', 2)]);
    expect(places.first.indexes, [2, 3]);
    expect(places.first.firstWrong, 2);
    expect(places[1].indexes, [0, 1, 4]);
    expect(places[1].firstWrong, 0);
  });

  test('more wrong comes first, whatever the % right', () {
    final places = of([q(0, '411', 'w'), q(1, '411', 'w'), q(2, '411', 'r'), q(3, '433', 'w')]);
    expect(places.map((p) => p.placeId), ['41', '43']);
  });

  test('Part 7 groups by section', () {
    final places = of([q(0, '701', 'w'), q(1, '704', 'w')]);
    expect(places.map((p) => p.placeId).toSet(), {'701', '704'});
  });

  test('a question placed only at a Part groups under the Part', () {
    expect(of([q(0, '8', 'w')]).single.placeId, '8');
  });

  test('places with nothing wrong are left out', () {
    expect(of([q(0, '411', 'r'), q(1, '433', 'w')]).map((p) => p.placeId), ['43']);
    expect(of([q(0, '411', 'r')]), isEmpty);
  });

  test('questions with no place come last as Elsewhere', () {
    final places = of([q(0, null, 'w'), q(1, null, 'w'), q(2, '411', 'w')]);
    expect(places.map((p) => p.placeId), ['41', null]);
    expect(places.last.wrong, 2);
  });

  test('an unanswered question counts as wrong', () {
    final p = of([q(0, '411', '-'), q(1, '411', 'r')]).single;
    expect(p.wrong, 1);
    expect(p.firstWrong, 0);
    expect((p.tally.right, p.tally.wrong, p.tally.notTried), (1, 0, 1));
  });
}
