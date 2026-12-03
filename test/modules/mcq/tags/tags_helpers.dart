import 'package:bank_format/bank_format.dart';
import 'package:lectrical_learn/modules/mcq/data/answer_log.dart';
import 'package:lectrical_learn/modules/mcq/data/session_repository.dart';

Question tq(String id, {List<String> tags = const [], String section = 's', int? difficulty}) => Question(
  id: id,
  sectionId: section,
  question: id,
  answers: const [
    Answer(text: 'right', correct: true),
    Answer(text: 'wrong'),
    Answer(text: 'other'),
  ],
  tags: tags,
  difficulty: difficulty,
);

Bank tagBank(
  List<Question> questions, {
  List<TagDef> topics = const [],
  List<TagDef> skills = const [],
  List<SectionDef> sections = const [SectionDef(id: 's', title: 'S', file: 's.yaml')],
}) => Bank(
  meta: const BankMeta(id: 'b', title: 'B'),
  sections: sections,
  questionsBySection: {
    for (final s in questions.map((q) => q.sectionId).toSet())
      s: [
        for (final q in questions)
          if (q.sectionId == s) q,
      ],
  },
  tests: const [],
  folder: 'banks/b',
  topics: topics,
  skills: skills,
);

var _minute = 0;

/// An answer, one minute after the last one made.
LoggedAnswer ans(String id, String text, {int? timeMs, bool hint = false}) => LoggedAnswer(
  questionId: id,
  sessionId: 'x',
  mode: SessionMode.practice,
  chosenText: text,
  correct: text == 'right',
  at: DateTime.utc(2026).add(Duration(minutes: _minute++)),
  hintUsed: hint,
  timeMs: timeMs,
);

/// Answers to [id] from a string: r = right, w = wrong, o = another wrong one.
List<LoggedAnswer> run(String id, String marks) => [
  for (final m in marks.split('')) ans(id, {'r': 'right', 'w': 'wrong', 'o': 'other'}[m]!),
];
