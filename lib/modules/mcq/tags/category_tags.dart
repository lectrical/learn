import 'package:bank_format/bank_format.dart';

import '../data/answer_log.dart';
import 'tag.dart';

/// The bank's topics. A bank with no topics uses its sections instead.
class TopicTags extends TagSource {
  const TopicTags();

  @override
  List<Tag> tags(Bank bank, AnswerLog log, Set<String> bookmarked) {
    if (bank.topics.isEmpty) return _sections(bank);
    final tags = [for (final t in bank.topics) _topic(bank, t)];
    final placed = {for (final t in tags) ...t.questionIds};
    final other = {
      for (final q in bank.allQuestions)
        if (!placed.contains(q.id)) q.id,
    };
    return [
      ...tags,
      if (other.isNotEmpty) Tag(id: '_other', title: 'Other', group: TagGroup.topics, questionIds: other),
    ];
  }

  Tag _topic(Bank bank, TagDef def) {
    final children = [for (final c in def.children) _topic(bank, c)];
    return Tag(
      id: def.id,
      title: def.title,
      group: TagGroup.topics,
      questionIds: {
        for (final q in bank.allQuestions)
          if (q.tags.contains(def.id)) q.id,
        for (final c in children) ...c.questionIds,
      },
      children: children,
    );
  }

  List<Tag> _sections(Bank bank) {
    Tag section(SectionDef s, List<Tag> children) => Tag(
      id: 'section:${s.id}',
      title: s.title,
      group: TagGroup.topics,
      questionIds: {for (final id in bank.sectionAndDescendants(s.id)) ..._idsIn(bank, id)},
      children: children,
    );
    return [
      for (final s in bank.sections)
        section(s, [
          if (s.children.isNotEmpty && _idsIn(bank, s.id).isNotEmpty)
            Tag(id: 'general:${s.id}', title: 'General', group: TagGroup.topics, questionIds: _idsIn(bank, s.id)),
          for (final c in s.children) section(c, const []),
        ]),
    ];
  }

  Set<String> _idsIn(Bank bank, String sectionId) => {
    for (final q in bank.questionsBySection[sectionId] ?? const <Question>[]) q.id,
  };
}

/// How a question is answered: from a table, with a formula, and so on.
class SkillTags extends TagSource {
  const SkillTags();

  @override
  List<Tag> tags(Bank bank, AnswerLog log, Set<String> bookmarked) => [
    for (final s in bank.skills)
      Tag(
        id: s.id,
        title: s.title,
        group: TagGroup.skills,
        questionIds: {
          for (final q in bank.allQuestions)
            if (q.tags.contains(s.id)) q.id,
        },
      ),
  ];
}

/// Easy, Medium and Hard, for banks that set a difficulty.
class DifficultyTags extends TagSource {
  const DifficultyTags();

  static const _titles = {1: 'Easy', 2: 'Medium', 3: 'Hard'};

  @override
  List<Tag> tags(Bank bank, AnswerLog log, Set<String> bookmarked) => [
    if (bank.allQuestions.any((q) => q.difficulty != null))
      for (final e in _titles.entries)
        Tag(
          id: '_difficulty-${e.key}',
          title: e.value,
          group: TagGroup.difficulty,
          questionIds: {
            for (final q in bank.allQuestions)
              if (q.difficulty == e.key) q.id,
          },
        ),
  ];
}
