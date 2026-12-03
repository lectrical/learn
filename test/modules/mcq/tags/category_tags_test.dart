import 'package:bank_format/bank_format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/data/answer_log.dart';
import 'package:lectrical_learn/modules/mcq/tags/category_tags.dart';
import 'package:lectrical_learn/modules/mcq/tags/tag.dart';

import 'tags_helpers.dart';

const earthing = TagDef(
  id: 'earthing',
  title: 'Earthing',
  children: [
    TagDef(id: 'bonding', title: 'Bonding'),
    TagDef(id: 'pme', title: 'PME'),
  ],
);
const fire = TagDef(id: 'fire', title: 'Fire');

List<Tag> from(TagSource source, Bank bank) => source.tags(bank, AnswerLog(const []), const {});

void main() {
  test('a big topic covers its smaller topics\' questions once each', () {
    final bank = tagBank(
      [
        tq('1', tags: ['bonding', 'pme']),
        tq('2', tags: ['pme']),
        tq('3', tags: ['fire']),
      ],
      topics: [earthing, fire],
    );
    final tags = from(const TopicTags(), bank);
    expect(tags.map((t) => t.title), ['Earthing', 'Fire']);
    expect(tags.first.questionIds, {'1', '2'});
    expect(tags.first.children.map((t) => t.questionIds), [
      {'1'},
      {'1', '2'},
    ]);
    expect(tags.first.group, TagGroup.topics);
    expect(tags.first.children.first.group, TagGroup.topics);
  });

  test('a question in two topics is in both', () {
    final bank = tagBank(
      [
        tq('1', tags: ['pme', 'fire']),
      ],
      topics: [earthing, fire],
    );
    expect(from(const TopicTags(), bank).map((t) => t.questionIds), [
      {'1'},
      {'1'},
    ]);
  });

  test('Other holds questions with no topic, last, and only when needed', () {
    final bank = tagBank(
      [
        tq('1', tags: ['fire']),
        tq('2', tags: ['tables']),
      ],
      topics: [fire],
      skills: [const TagDef(id: 'tables', title: 'Tables')],
    );
    final tags = from(const TopicTags(), bank);
    expect(tags.map((t) => t.title), ['Fire', 'Other']);
    expect(tags.last.id, '_other');
    expect(tags.last.questionIds, {'2'});
    expect(
      from(
        const TopicTags(),
        tagBank(
          [
            tq('1', tags: ['fire']),
          ],
          topics: [fire],
        ),
      ).map((t) => t.title),
      ['Fire'],
    );
  });

  test('a bank with no topics uses its sections', () {
    final bank = tagBank(
      [tq('1', section: 'p4'), tq('2', section: 'ads'), tq('3', section: 'deep'), tq('4', section: 'p6')],
      sections: const [
        SectionDef(
          id: 'p4',
          title: 'Part 4',
          file: 'a',
          children: [
            SectionDef(
              id: 'ads',
              title: 'ADS',
              file: 'b',
              children: [SectionDef(id: 'deep', title: 'Deep', file: 'c')],
            ),
          ],
        ),
        SectionDef(id: 'p6', title: 'Part 6', file: 'd'),
      ],
    );
    final tags = from(const TopicTags(), bank);
    expect(tags.map((t) => t.title), ['Part 4', 'Part 6']);
    expect(tags.map((t) => t.id), ['section:p4', 'section:p6']);
    expect(tags.first.questionIds, {'1', '2', '3'});
    expect(tags.first.children.map((t) => t.title), ['General', 'ADS']);
    expect(tags.first.children.map((t) => t.id), ['general:p4', 'section:ads']);
    expect(tags.first.children.map((t) => t.questionIds), [
      {'1'},
      {'2', '3'},
    ]);
    expect(tags.last.children, isEmpty);
  });

  test('a section with children but no questions of its own has no General row', () {
    final bank = tagBank(
      [tq('2', section: 'ads')],
      sections: const [
        SectionDef(
          id: 'p4',
          title: 'Part 4',
          children: [SectionDef(id: 'ads', title: 'ADS', file: 'b')],
        ),
      ],
    );
    expect(from(const TopicTags(), bank).single.children.map((t) => t.title), ['ADS']);
  });

  test('skills are in bank order, and none when the bank has none', () {
    final bank = tagBank(
      [
        tq('1', tags: ['tables']),
        tq('2', tags: ['tables', 'formulas']),
      ],
      skills: const [
        TagDef(id: 'formulas', title: 'Formulas'),
        TagDef(id: 'tables', title: 'Tables'),
      ],
    );
    final tags = from(const SkillTags(), bank);
    expect(tags.map((t) => (t.title, t.questionIds.length)), [('Formulas', 1), ('Tables', 2)]);
    expect(tags.first.group, TagGroup.skills);
    expect(from(const SkillTags(), tagBank([tq('1')])), isEmpty);
  });

  test('difficulty shows only when some question has one', () {
    expect(from(const DifficultyTags(), tagBank([tq('1')])), isEmpty);
    final tags = from(const DifficultyTags(), tagBank([tq('1', difficulty: 3), tq('2')]));
    expect(tags.map((t) => t.title), ['Easy', 'Medium', 'Hard']);
    expect(tags.map((t) => t.questionIds), [
      <String>{},
      <String>{},
      {'1'},
    ]);
    expect(tags.first.group, TagGroup.difficulty);
  });
}
