import 'package:bank_format/bank_format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/data/answer_log.dart';
import 'package:lectrical_learn/modules/mcq/tags/book_tags.dart';
import 'package:lectrical_learn/modules/mcq/tags/tag.dart';

import '../../../helpers/fixture_bank.dart';

void main() {
  final bank = placedBank();
  final tags = const BookTags().tags(bank, AnswerLog(const []), const {});

  test('chapters with questions become tags with their sections', () {
    expect(tags.every((t) => t.group == TagGroup.book), isTrue);
    expect(tags.map((t) => t.id), ['book-41', 'book-43', 'book-46', 'book-52', 'book-53']);
    final c43 = tags.firstWhere((t) => t.id == 'book-43');
    expect(c43.title, 'Chapter 43 · Protection against overcurrent');
    expect(c43.questionIds, {'q-50000001'});
    expect(c43.children.map((t) => (t.id, t.title)), [('book-433', 'Section 433 · Overload')]);
    final c53 = tags.firstWhere((t) => t.id == 'book-53');
    expect(c53.children.map((t) => t.id), ['book-533', 'book-537']);
    expect(c53.questionIds, {'q-50000004', 'q-50000005'});
  });

  test('questions with no place are in no book tag', () {
    final b = placedBank();
    final unplaced = b.allQuestions.first.copyWith(id: 'q-5000009f', reference: () => 'BS 7671 Appendix 4');
    final more = Bank(
      meta: b.meta,
      sections: b.sections,
      folder: b.folder,
      tests: const [],
      book: b.book,
      questionsBySection: {'all': [...b.allQuestions, unplaced]},
    );
    final all = const BookTags().tags(more, AnswerLog(const []), const {});
    expect(all.expand((t) => [t, ...t.children]).any((t) => t.questionIds.contains('q-5000009f')), isFalse);
  });
}
