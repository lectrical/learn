import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/data/answer_log.dart';
import 'package:lectrical_learn/modules/mcq/tags/topic_label.dart';

import 'tags_helpers.dart';

TopicScore score(String marks) => scoreOf({'q1'}, AnswerLog(run('q1', marks)));
String rights(int right, int total) => 'w' * (total - right) + 'r' * right;

void main() {
  test('labels', () {
    expect(score('').label, TopicLabel.notEnough);
    expect(score('rrrr').label, TopicLabel.notEnough);
    expect(score(rights(2, 5)).label, TopicLabel.weak);
    expect(score(rights(9, 19)).label, TopicLabel.weak); // 47%
    expect(score(rights(5, 10)).label, TopicLabel.gettingThere); // exactly 50%
    expect(score(rights(15, 19)).label, TopicLabel.gettingThere); // 78.9%
    expect(score(rights(8, 10)).label, TopicLabel.strong); // exactly 80%
    expect(score('rrrrr').label, TopicLabel.strong);
  });

  test('only the latest 20 answers count', () {
    final s = score('w' * 30 + 'r' * 20);
    expect((s.right, s.total, s.percent), (20, 20, 100));
    expect(s.label, TopicLabel.strong);
  });

  test('only this topic\'s questions count', () {
    final s = scoreOf({'q1'}, AnswerLog([...run('q1', 'rr'), ...run('q2', 'wwww')]));
    expect((s.right, s.total), (2, 2));
  });

  test('percent of nothing is 0', () => expect(score('').percent, 0));

  test('trend compares the last 5 with the 5 before', () {
    expect(score('wwwwrrrrr').trend, Trend.none); // 9 answers
    expect(score('wwwrrrrrrr').trend, Trend.improving); // 2 then 5
    expect(score('wwrrrrrrrr').trend, Trend.improving); // 3 then 5: exactly 2 more
    expect(score('wrrrrrrrrr').trend, Trend.none); // 4 then 5
    expect(score('rrrrrrrrww').trend, Trend.slipping); // 5 then 3
    expect(score('rrrrrrrrrw').trend, Trend.none);
  });

  test('words for each label', () {
    expect(TopicLabel.values.map((l) => l.text), ['Not enough answers yet', 'Weak', 'Getting there', 'Strong']);
  });
}
