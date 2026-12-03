import '../data/answer_log.dart';

/// How well the learner is doing on a topic or skill.
enum TopicLabel {
  notEnough('Not enough answers yet'),
  weak('Weak'),
  gettingThere('Getting there'),
  strong('Strong');

  const TopicLabel(this.text);

  final String text;
}

enum Trend { none, improving, slipping }

/// The learner's score on some questions.
class TopicScore {
  const TopicScore({required this.label, required this.trend, required this.right, required this.total});

  final TopicLabel label;
  final Trend trend;

  /// Right answers out of the latest [total].
  final int right;
  final int total;

  double get percent => total == 0 ? 0 : right * 100 / total;
}

/// Scores the latest 20 answers to [questionIds], so old mistakes fade.
TopicScore scoreOf(Set<String> questionIds, AnswerLog log) {
  final all = log.forQuestions(questionIds);
  final recent = all.length <= 20 ? all : all.sublist(all.length - 20);
  final right = _right(recent);
  final total = recent.length;
  // Whole numbers, so a score is never rounded up into a better label.
  final label = total < 5
      ? TopicLabel.notEnough
      : right * 100 < total * 50
      ? TopicLabel.weak
      : right * 100 < total * 80
      ? TopicLabel.gettingThere
      : TopicLabel.strong;
  return TopicScore(label: label, trend: _trend(all), right: right, total: total);
}

/// The last 5 answers against the 5 before them.
Trend _trend(List<LoggedAnswer> answers) {
  final n = answers.length;
  if (n < 10) return Trend.none;
  final change = _right(answers.sublist(n - 5)) - _right(answers.sublist(n - 10, n - 5));
  if (change >= 2) return Trend.improving;
  if (change <= -2) return Trend.slipping;
  return Trend.none;
}

int _right(List<LoggedAnswer> answers) => answers.where((a) => a.correct).length;
