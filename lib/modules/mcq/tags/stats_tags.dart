import 'package:bank_format/bank_format.dart';

import '../data/answer_log.dart';
import 'tag.dart';

/// What a [StatsRule] can look at for one question.
class StatsInput {
  const StatsInput({required this.answers, required this.bookmarked, required this.usualTimeMs});

  /// This question's answers, oldest first.
  final List<LoggedAnswer> answers;
  final bool bookmarked;

  /// How long the learner usually takes, or null until there is enough to go on.
  final double? usualTimeMs;

  /// The last [n] answers, or all of them if there are fewer.
  List<LoggedAnswer> last(int n) => answers.length <= n ? answers : answers.sublist(answers.length - n);
}

/// One stats tag: a name, and which questions it covers.
class StatsRule {
  const StatsRule({required this.id, required this.title, required this.covers});

  final String id;
  final String title;
  final bool Function(StatsInput input) covers;
}

/// Every stats tag, in display order. To add one, write its rule here.
const statsRules = <StatsRule>[
  StatsRule(id: 'often-wrong', title: 'Often wrong', covers: _oftenWrong),
  StatsRule(id: wrongLastTimeId, title: 'Wrong last time', covers: _wrongLastTime),
  StatsRule(id: 'same-mistake', title: 'Same mistake', covers: _sameMistake),
  StatsRule(id: 'slow', title: 'Slow', covers: _slow),
  StatsRule(id: 'needed-hint', title: 'Needed a hint', covers: _neededHint),
  StatsRule(id: 'hard-to-find', title: 'Hard to find', covers: _hardToFind),
  StatsRule(id: 'not-seen', title: 'Not seen yet', covers: _notSeen),
  StatsRule(id: bookmarkedId, title: 'Bookmarked', covers: _bookmarked),
];

const wrongLastTimeId = 'wrong-last-time';
const bookmarkedId = 'bookmarked';

bool _oftenWrong(StatsInput i) => i.last(3).where((a) => !a.correct).length >= 2;

bool _wrongLastTime(StatsInput i) => i.answers.isNotEmpty && !i.answers.last.correct;

bool _sameMistake(StatsInput i) {
  final wrong = [
    for (final a in i.last(5))
      if (!a.correct) a.chosenText,
  ];
  return wrong.toSet().length < wrong.length;
}

bool _slow(StatsInput i) {
  final usual = i.usualTimeMs;
  final latest = i.answers.where((a) => a.timeMs != null).lastOrNull;
  return usual != null && latest != null && latest.timeMs! >= usual * 2;
}

bool _neededHint(StatsInput i) => i.answers.isNotEmpty && i.answers.last.hintUsed;

/// The latest answer where the learner picked a place had a wrong pick.
bool _hardToFind(StatsInput i) {
  final latest = i.answers.where((a) => a.chapterPick != null || a.sectionPick != null).lastOrNull;
  if (latest == null) return false;
  return latest.chapterPick?.right == false || latest.sectionPick?.right == false;
}

bool _notSeen(StatsInput i) => i.answers.isEmpty;

bool _bookmarked(StatsInput i) => i.bookmarked;

/// Tags worked out from the learner's own answers.
class StatsTags extends TagSource {
  const StatsTags();

  @override
  List<Tag> tags(Bank bank, AnswerLog log, Set<String> bookmarked) {
    final usual = usualTimeMs(log);
    final inputs = {
      for (final q in bank.allQuestions)
        q.id: StatsInput(answers: log.forQuestion(q.id), bookmarked: bookmarked.contains(q.id), usualTimeMs: usual),
    };
    return [
      for (final rule in statsRules)
        Tag(
          id: rule.id,
          title: rule.title,
          group: TagGroup.stats,
          questionIds: {
            for (final e in inputs.entries)
              if (rule.covers(e.value)) e.key,
          },
        ),
    ];
  }
}

/// The middle of the last 100 timed answers, or null with fewer than 20.
double? usualTimeMs(AnswerLog log) {
  final times = [for (final a in log.answers) ?a.timeMs];
  if (times.length < 20) return null;
  return median(times.length <= 100 ? times : times.sublist(times.length - 100));
}

/// The middle value, or the mean of the middle two. [values] can't be empty.
double median(List<int> values) {
  final sorted = [...values]..sort();
  final mid = sorted.length ~/ 2;
  return sorted.length.isOdd ? sorted[mid].toDouble() : (sorted[mid - 1] + sorted[mid]) / 2;
}
