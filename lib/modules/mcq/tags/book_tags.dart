import 'package:bank_format/bank_format.dart';

import '../data/answer_log.dart';
import '../engine/place_choices.dart';
import 'tag.dart';

/// Places in the book: one tag per Part that has questions, holding its
/// chapters, which hold their sections. In Part 7 the sections sit straight
/// under the Part. A tag holds every question placed anywhere under it,
/// including questions placed at its own level with nothing deeper.
/// Questions whose place isn't known are in none.
class BookTags extends TagSource {
  const BookTags();

  @override
  List<Tag> tags(Bank bank, AnswerLog log, Set<String> bookmarked) {
    // Each place id → its questions, and each place → the places under it.
    final questions = <String, Set<String>>{};
    final under = <String, Set<String>>{};
    for (final q in bank.allQuestions) {
      final p = placeOfQuestion(q);
      if (p == null) continue;
      final path = [p.part, ?p.chapter, ?p.section];
      for (final (i, id) in path.indexed) {
        questions.putIfAbsent(id, () => {}).add(q.id);
        if (i > 0) under.putIfAbsent(path[i - 1], () => {}).add(id);
      }
    }
    List<String> sorted(Iterable<String> ids) => ids.toList()..sort((a, b) => int.parse(a).compareTo(int.parse(b)));
    Tag tagFor(String id) => Tag(
      id: 'book-$id',
      title: placeLabel(bank, id),
      group: TagGroup.book,
      questionIds: questions[id]!,
      children: [for (final child in sorted(under[id] ?? const {})) tagFor(child)],
    );
    final parts = questions.keys.where((id) => id.length == 1);
    return [for (final part in sorted(parts)) tagFor(part)];
  }
}

/// The place id a book tag stands for: `book-41` → `41`.
String placeIdOf(Tag tag) => tag.id.substring('book-'.length);

/// The book tags from the Part down to the one with [tagId], or empty when
/// there is none.
List<Tag> tagPath(List<Tag> tags, String tagId) {
  for (final t in tags) {
    if (t.group != TagGroup.book) continue;
    if (t.id == tagId) return [t];
    final below = tagPath(t.children, tagId);
    if (below.isNotEmpty) return [t, ...below];
  }
  return const [];
}
