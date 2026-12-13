import 'package:bank_format/bank_format.dart';

import '../data/answer_log.dart';
import '../engine/place_choices.dart';
import 'tag.dart';

/// Places in the book: one tag per chapter that has questions, with its
/// sections as smaller tags. Questions whose place isn't known are in none.
class BookTags extends TagSource {
  const BookTags();

  @override
  List<Tag> tags(Bank bank, AnswerLog log, Set<String> bookmarked) {
    final byChapter = <String, Set<String>>{};
    final bySection = <String, Map<String, Set<String>>>{};
    for (final q in bank.allQuestions) {
      final p = placeOfQuestion(q);
      final chapter = p?.chapter;
      if (chapter == null) continue;
      byChapter.putIfAbsent(chapter, () => {}).add(q.id);
      final section = p!.section;
      if (section != null) bySection.putIfAbsent(chapter, () => {}).putIfAbsent(section, () => {}).add(q.id);
    }
    int number(String id) => int.parse(id);
    final chapters = byChapter.keys.toList()..sort((a, b) => number(a).compareTo(number(b)));
    return [
      for (final c in chapters)
        Tag(
          id: 'book-$c',
          title: placeLabel(bank, c),
          group: TagGroup.book,
          questionIds: byChapter[c]!,
          children: [
            for (final s in (bySection[c]?.keys.toList() ?? <String>[])..sort((a, b) => number(a).compareTo(number(b))))
              Tag(id: 'book-$s', title: placeLabel(bank, s), group: TagGroup.book, questionIds: bySection[c]![s]!),
          ],
        ),
    ];
  }
}
