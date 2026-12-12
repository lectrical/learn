import 'package:bank_format/bank_format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/data/answer_log.dart';
import 'package:lectrical_learn/modules/mcq/data/place_scores.dart';
import 'package:lectrical_learn/modules/mcq/data/session_repository.dart';

const book = [
  BookEntry(id: '4', title: 'Four', children: [
    BookEntry(id: '43', title: 'Overcurrent', confusedWith: ['533']),
    BookEntry(id: '46', title: 'Isolation', confusedWith: ['537']),
  ]),
  BookEntry(id: '5', title: 'Five', children: [
    BookEntry(id: '53', title: 'Switchgear', children: [
      BookEntry(id: '533', title: 'Overcurrent devices'),
      BookEntry(id: '537', title: 'Isolation devices'),
    ]),
  ]),
];

final bank = Bank(
  meta: const BankMeta(id: 'b', title: 'B'),
  sections: const [],
  questionsBySection: const {},
  tests: const [],
  folder: 'banks/b',
  book: book,
);

LoggedAnswer answer({PlacePick? chapter, PlacePick? section}) => LoggedAnswer(
  questionId: 'q',
  sessionId: 's',
  mode: SessionMode.practice,
  chosenText: 'a',
  correct: true,
  at: DateTime.utc(2026, 12, 12),
  chapterPick: chapter,
  sectionPick: section,
);

void main() {
  test('overlap scores count picks where the twin was offered', () {
    final log = AnswerLog([
      answer(chapter: const PlacePick(chosen: '43', correct: '43', offered: ['41', '43', '53', '46'])),
      answer(chapter: const PlacePick(chosen: '43', correct: '53', offered: ['53', '43', '52', '54'])),
    ]);
    final scores = overlapScores(bank, log);
    expect(scores.single.places, ['43', '533']);
    expect((scores.single.right, scores.single.total), (1, 2));
  });

  test('a pick where the twin was not offered does not count', () {
    final log = AnswerLog([
      answer(chapter: const PlacePick(chosen: '43', correct: '43', offered: ['41', '43', '42', '44'])),
    ]);
    expect(overlapScores(bank, log), isEmpty);
  });

  test('overlaps are weakest first', () {
    final log = AnswerLog([
      answer(chapter: const PlacePick(chosen: '43', correct: '43', offered: ['43', '53'])),
      answer(chapter: const PlacePick(chosen: '53', correct: '46', offered: ['46', '53'])),
    ]);
    expect(overlapScores(bank, log).map((s) => s.places.first), ['46', '43']);
  });

  test('chapter scores are weakest first', () {
    final log = AnswerLog([
      answer(chapter: const PlacePick(chosen: '41', correct: '41', offered: ['41', '43'])),
      answer(chapter: const PlacePick(chosen: '41', correct: '43', offered: ['41', '43'])),
      answer(chapter: const PlacePick(chosen: '43', correct: '43', offered: ['41', '43'])),
      answer(),
    ]);
    final scores = chapterScores(log);
    expect(scores.map((s) => (s.chapter, s.right, s.total)), [('43', 1, 2), ('41', 1, 1)]);
  });
}
