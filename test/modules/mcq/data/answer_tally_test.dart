import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/data/answer_log.dart';
import 'package:lectrical_learn/modules/mcq/data/progress_db.dart';

import '../tags/tags_helpers.dart';

SessionItem item(int position, {int? chosen, bool? correct}) => SessionItem(
  id: 'i$position',
  sessionId: 's',
  position: position,
  questionId: 'q$position',
  snapshotJson: '{}',
  chosenIndex: chosen,
  isCorrect: correct,
  flagged: false,
  hintUsed: false,
  timeMs: 0,
  keysChecked: false,
  hintSteps: 0,
);

void main() {
  test('a question counts by its latest answer', () {
    final log = AnswerLog([...run('a', 'wr'), ...run('b', 'rw'), ...run('c', 'r')]);
    final t = log.tally({'a', 'b', 'c', 'd'});
    expect((t.right, t.wrong, t.notTried), (2, 1, 1));
  });

  test('answers to questions outside the set are ignored', () {
    expect(AnswerLog(run('x', 'r')).tally({'a'}).notTried, 1);
  });

  test('% right is rounded down and never flatters', () {
    expect(const AnswerTally(right: 2, wrong: 0, notTried: 1).percentRight, 66);
    expect(const AnswerTally(right: 0, wrong: 0, notTried: 0).percentRight, 0);
  });

  test('a summary says Not started before any answer, then the words', () {
    expect(const AnswerTally(right: 0, wrong: 0, notTried: 40).summary, 'Not started · 40 questions');
    expect(const AnswerTally(right: 0, wrong: 0, notTried: 1).summary, 'Not started · 1 question');
    expect(const AnswerTally(right: 1, wrong: 0, notTried: 3).summary, '1 right · 0 wrong · 3 not tried');
  });

  test('tried means something was answered', () {
    expect(const AnswerTally(right: 0, wrong: 0, notTried: 3).tried, isFalse);
    expect(const AnswerTally(right: 0, wrong: 1, notTried: 3).tried, isTrue);
    expect(const AnswerTally(right: 1, wrong: 1, notTried: 3).total, 5);
  });

  test('words and spoken words', () {
    const t = AnswerTally(right: 130, wrong: 50, notTried: 525);
    expect(t.words(), '130 right · 50 wrong · 525 not tried');
    expect(const AnswerTally(right: 43, wrong: 17, notTried: 0).words(), '43 right · 17 wrong');
    expect(
      const AnswerTally(right: 1, wrong: 0, notTried: 2).words(notTried: 'not answered'),
      '1 right · 0 wrong · 2 not answered',
    );
    expect(t.spoken, '18% right: 130 right, 50 wrong, 525 not tried');
    expect(const AnswerTally(right: 43, wrong: 17, notTried: 0).spoken, '71% right: 43 right, 17 wrong');
    expect(const AnswerTally(right: 0, wrong: 0, notTried: 40).spoken, 'Not tried yet: 40 questions');
    expect(const AnswerTally(right: 0, wrong: 0, notTried: 1).spoken, 'Not tried yet: 1 question');
  });

  test("a session's items count right, wrong and not answered", () {
    final t = AnswerTally.ofItems([item(0, chosen: 0, correct: true), item(1, chosen: 1, correct: false), item(2)]);
    expect((t.right, t.wrong, t.notTried), (1, 1, 1));
  });
}
