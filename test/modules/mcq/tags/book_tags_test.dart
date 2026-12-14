import 'package:bank_format/bank_format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/data/answer_log.dart';
import 'package:lectrical_learn/modules/mcq/tags/book_tags.dart';
import 'package:lectrical_learn/modules/mcq/tags/tag.dart';

import '../../../helpers/fixture_bank.dart';

List<Tag> tagsOf(Bank bank) => const BookTags().tags(bank, AnswerLog(const []), const {});

Iterable<Tag> everyTag(List<Tag> tags) => tags.expand((t) => [t, ...everyTag(t.children)]);

Tag byId(List<Tag> tags, String id) => everyTag(tags).firstWhere((t) => t.id == id);

void main() {
  final tags = tagsOf(placedBank());

  test('Parts hold their chapters, and chapters their sections', () {
    expect(everyTag(tags).every((t) => t.group == TagGroup.book), isTrue);
    expect(tags.map((t) => t.id), ['book-4', 'book-5']);
    final p4 = tags.first;
    expect(p4.title, 'Part 4 · Protection for safety');
    expect(p4.questionIds, {'q-50000000', 'q-50000001', 'q-50000002'});
    expect(p4.children.map((t) => t.id), ['book-41', 'book-43', 'book-46']);
    final c43 = p4.children[1];
    expect(c43.title, 'Chapter 43 · Protection against overcurrent');
    expect(c43.questionIds, {'q-50000001'});
    expect(c43.children.map((t) => (t.id, t.title)), [('book-433', 'Section 433 · Overload')]);
    final c53 = byId(tags, 'book-53');
    expect(c53.children.map((t) => t.id), ['book-533', 'book-537']);
    expect(c53.questionIds, {'q-50000004', 'q-50000005'});
  });

  group('places at different levels', () {
    final levels = tagsOf(placedLevelsBank());

    test('a question placed at a chapter with no section is in the chapter and its Part', () {
      expect(byId(levels, 'book-4').questionIds, contains('q-5000000a'));
      final c42 = byId(levels, 'book-42');
      expect(c42.questionIds, {'q-5000000a'});
      expect(c42.children, isEmpty);
    });

    test('Part 7 sections sit straight under the Part', () {
      final p7 = byId(levels, 'book-7');
      expect(p7.children.map((t) => t.id), ['book-701']);
      expect(p7.children.single.children, isEmpty);
      expect(p7.questionIds, {'q-5000000b'});
    });

    test('a question placed only at a Part is in that Part', () {
      final p8 = byId(levels, 'book-8');
      expect(p8.questionIds, {'q-5000000c'});
      expect(p8.children, isEmpty);
    });

    test('Parts come in number order', () {
      expect(levels.map((t) => t.id), ['book-4', 'book-5', 'book-7', 'book-8']);
    });
  });

  test('tagPath gives the Part, chapter and section', () {
    expect(tagPath(tags, 'book-433').map((t) => t.id), ['book-4', 'book-43', 'book-433']);
    expect(tagPath(tags, 'book-5').map((t) => t.id), ['book-5']);
    expect(tagPath(tags, 'book-99'), isEmpty);
  });

  test('placeIdOf strips the tag prefix', () => expect(placeIdOf(byId(tags, 'book-433')), '433'));

  test('a question referring to Part 2 is in a Part 2 tag, first in the list', () {
    final b = placedBank();
    final definition = b.allQuestions.first.copyWith(id: 'q-5000009e', reference: () => 'BS 7671 Part 2 (Definitions)');
    final more = Bank(
      meta: b.meta,
      sections: b.sections,
      folder: b.folder,
      tests: const [],
      book: b.book,
      questionsBySection: {'all': [...b.allQuestions, definition]},
    );
    final withPart2 = tagsOf(more);
    expect(withPart2.map((t) => t.id), ['book-2', 'book-4', 'book-5']);
    expect(withPart2.first.questionIds, {'q-5000009e'});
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
    expect(everyTag(tagsOf(more)).any((t) => t.questionIds.contains('q-5000009f')), isFalse);
  });
}
