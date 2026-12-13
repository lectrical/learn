import 'package:bank_format/bank_format.dart';

import '../data/answer_log.dart';
import 'book_tags.dart';
import 'category_tags.dart';
import 'stats_tags.dart';

/// Which set of choices a tag belongs to. Choices in the same group add
/// together; choices in different groups narrow each other.
enum TagGroup { topics, skills, difficulty, book, stats }

/// Something a learner can choose: a topic, a skill, or something worked out
/// from their answers. It is just a name and the questions it covers.
class Tag {
  const Tag({
    required this.id,
    required this.title,
    required this.group,
    required this.questionIds,
    this.children = const [],
  });

  final String id;
  final String title;
  final TagGroup group;
  final Set<String> questionIds;

  /// Smaller topics. Empty for everything else.
  final List<Tag> children;
}

/// The parent of every kind of tag.
abstract class TagSource {
  const TagSource();

  List<Tag> tags(Bank bank, AnswerLog log, Set<String> bookmarked);
}

/// Every kind of tag. To add a kind, write a [TagSource] and list it here.
const tagSources = <TagSource>[TopicTags(), SkillTags(), DifficultyTags(), BookTags(), StatsTags()];

/// Every tag for [bank], in display order within each group.
List<Tag> allTags(Bank bank, AnswerLog log, Set<String> bookmarked) => [
  for (final s in tagSources) ...s.tags(bank, log, bookmarked),
];
