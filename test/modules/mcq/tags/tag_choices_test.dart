import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/tags/tag.dart';
import 'package:lectrical_learn/modules/mcq/tags/tag_choices.dart';

Tag tag(String id, TagGroup group, Set<String> ids, [List<Tag> children = const []]) =>
    Tag(id: id, title: id.toUpperCase(), group: group, questionIds: ids, children: children);

final bonding = tag('bonding', TagGroup.topics, {'1', '2'});
final pme = tag('pme', TagGroup.topics, {'2', '3'});
final earthing = tag('earthing', TagGroup.topics, {'1', '2', '3'}, [bonding, pme]);
final fire = tag('fire', TagGroup.topics, {'4', '5'});
final tables = tag('tables', TagGroup.skills, {'1', '4'});
final formulas = tag('formulas', TagGroup.skills, {'5', '6'});
final easy = tag('easy', TagGroup.difficulty, {'1', '3', '5'});
final wrong = tag('wrong', TagGroup.stats, {'1', '5'});
final slow = tag('slow', TagGroup.stats, {'6'});

final tags = [earthing, fire, tables, formulas, easy, wrong, slow];
final all = {'1', '2', '3', '4', '5', '6'};

TagChoices choices([List<Tag> on = const [], Set<String>? limit]) =>
    on.fold(TagChoices(tags, allIds: all, limit: limit), (c, t) => c.toggle(t));

final s411 = tag('book-411', TagGroup.book, {'1'});
final s415 = tag('book-415', TagGroup.book, {'2'});
final c41 = tag('book-41', TagGroup.book, {'1', '2', '3'}, [s411, s415]); // '3' has no section
final p4 = tag('book-4', TagGroup.book, {'1', '2', '3'}, [c41]);
final c53 = tag('book-53', TagGroup.book, {'4', '5'});
final p5 = tag('book-5', TagGroup.book, {'4', '5'}, [c53]);

/// Choices over [tags] and the places, with [on] ticked and [place] chosen.
TagChoices placed([List<Tag> on = const [], Tag? place]) {
  final start = on.fold(TagChoices([...tags, p4, p5], allIds: all), (c, t) => c.toggle(t));
  return place == null ? start : start.choosePlace(place);
}

void main() {
  test('nothing chosen matches everything', () {
    expect(choices().matching, all);
    expect(choices().chosenTitles, isEmpty);
  });

  test('two topics add together', () => expect(choices([bonding, fire]).matching, {'1', '2', '4', '5'}));

  test('a topic and a stats choice must both match', () => expect(choices([fire, wrong]).matching, {'5'}));

  test('difficulty is its own group', () {
    expect(choices([tables, easy]).matching, {'1'});
    expect(choices([tables, easy]).chosenIn(TagGroup.skills), 1);
    expect(choices([tables, easy]).chosenIn(TagGroup.difficulty), 1);
  });

  test('counts use the other groups only', () {
    final c = choices([fire, tables]);
    expect(c.count(bonding), 1); // question 1 is a tables one; that fire is ticked doesn't matter
    expect(c.count(fire), 1);
    expect(c.count(formulas), 1); // question 5 is in fire; that tables is ticked doesn't matter
  });

  test('toggling a big topic ticks every smaller one, then unticks them', () {
    final on = choices([earthing]);
    expect(on.isOn(earthing), isTrue);
    expect(on.isOn(bonding), isTrue);
    expect(on.childrenOn(earthing), (on: 2, of: 2));
    expect(on.chosenIn(TagGroup.topics), 2);
    final off = on.toggle(earthing);
    expect(off.isOn(bonding), isFalse);
    expect(off.chosenIn(TagGroup.topics), 0);
  });

  test('a part-chosen big topic is filled by a tap, not emptied', () {
    final c = choices([bonding]);
    expect(c.isOn(earthing), isFalse);
    expect(c.childrenOn(earthing), (on: 1, of: 2));
    expect(c.toggle(earthing).isOn(earthing), isTrue);
  });

  test('a big topic ticks only the smaller ones that have questions now', () {
    final c = choices([tables, earthing]); // tables leaves pme with none
    expect(c.isOn(bonding), isTrue);
    expect(c.isOn(pme), isFalse);
    expect(c.toggle(earthing).chosenIn(TagGroup.topics), 0);
  });

  test('a topic with none cannot be ticked, but a ticked one can be unticked', () {
    expect(choices([formulas]).toggle(bonding).isOn(bonding), isFalse);
    final c = choices([pme, bonding, wrong]); // wrong leaves pme with none
    expect(c.count(pme), 0);
    expect(c.isOn(pme), isTrue);
    expect(c.toggle(pme).isOn(pme), isFalse);
  });

  test('a stats choice left with none is dropped when a topic changes', () {
    final c = choices([slow, formulas]).toggle(formulas);
    expect(c.isOn(slow), isTrue);
    // Fire can't be ticked while only 'slow' is on, so tick both then change.
    final both = choices([fire, wrong]).toggle(bonding).toggle(fire);
    expect(both.isOn(wrong), isTrue);
    final dropped = choices([bonding, pme, wrong]).toggle(bonding);
    expect(dropped.isOn(wrong), isFalse);
    expect(dropped.isOn(pme), isTrue);
  });

  test('a topic change that makes skills and stats clash drops the stats choice', () {
    final a = tag('a', TagGroup.topics, {'1', '2'});
    final b = tag('b', TagGroup.topics, {'3'});
    final s = tag('s', TagGroup.skills, {'1', '3'});
    final s2 = tag('s2', TagGroup.skills, {'2'});
    final x = tag('x', TagGroup.stats, {'2', '3'});
    final start = [
      a,
      b,
      s,
      s2,
      x,
    ].fold(TagChoices([a, b, s, s2, x], allIds: {'1', '2', '3'}), (c, t) => t == s2 ? c : c.toggle(t));
    expect(start.matching, {'3'});
    final c = start.toggle(b); // leaves topic a: s has {1}, x has {2}
    expect(c.isOn(a), isTrue);
    expect(c.isOn(x), isFalse); // stats gives way before skills
    expect(c.isOn(s), isTrue);
    expect(c.matching, {'1'});
  });

  test('a skill change unticks a stats choice, not the skill', () {
    final s = tag('s', TagGroup.skills, {'1'});
    final x = tag('x', TagGroup.stats, {'1'});
    final y = tag('y', TagGroup.stats, {'2', '3'});
    final c = [x, y, s].fold(TagChoices([s, x, y], allIds: {'1', '2', '3'}), (c, t) => c.toggle(t));
    expect((c.isOn(s), c.isOn(x), c.isOn(y)), (true, true, false));
  });

  test('a stats change unticks a skill, not the stats choice', () {
    final s = tag('s', TagGroup.skills, {'1'});
    final s2 = tag('s2', TagGroup.skills, {'3'});
    final y = tag('y', TagGroup.stats, {'2', '3'});
    final c = [s, s2, y].fold(TagChoices([s, s2, y], allIds: {'1', '2', '3'}), (c, t) => c.toggle(t));
    expect((c.isOn(s), c.isOn(s2), c.isOn(y)), (false, true, true));
  });

  test('the limit applies to counts and matching, and removing it keeps ticks', () {
    final c = choices([earthing], {'1', '4'});
    expect(c.matching, {'1'});
    expect(c.count(fire), 1);
    expect(c.count(pme), 0);
    final free = c.withoutLimit();
    expect(free.isOn(bonding), isTrue);
    expect(free.matching, {'1', '2'});
  });

  test('a limit with no questions matches none', () => expect(choices(const [], {}).matching, isEmpty));

  test('clear unticks everything but keeps the limit', () {
    final c = choices([bonding], {'1', '4'}).clear();
    expect(c.chosenTitles, isEmpty);
    expect(c.matching, {'1', '4'});
  });

  test('a fully chosen topic goes by its own name', () {
    expect(choices([slow.group == TagGroup.stats ? wrong : slow, bonding]).chosenTitles, ['BONDING', 'WRONG']);
    expect(choices([easy, tables, earthing]).chosenTitles, ['BONDING', 'TABLES', 'EASY']);
    expect(choices([fire, earthing]).chosenTitles, ['EARTHING', 'FIRE']);
  });

  test('new tags drop choices that have gone', () {
    final c = choices([bonding, fire]).withTags([fire, tables], {'4', '5'});
    expect(c.chosenTitles, ['FIRE']);
    expect(c.matching, {'4', '5'});
  });

  test('new tags drop a topic left with no questions at all', () {
    final c = choices([bonding]).withTags([tag('bonding', TagGroup.topics, {}), fire], {'4', '5'});
    expect(c.chosenTitles, isEmpty);
    expect(c.matching, {'4', '5'});
  });

  test('new tags drop a topic left with no questions inside the limit', () {
    final c = choices([bonding], {'1', '4'}).withTags(
      [
        tag('bonding', TagGroup.topics, {'2'}),
        fire,
      ],
      all,
      limit: {'1', '4'},
    );
    expect(c.chosenTitles, isEmpty);
    expect(c.matching, {'1', '4'});
  });

  test('new tags then drop a choice left with none', () {
    final c = choices([fire, wrong]).withTags([
      fire,
      tag('wrong', TagGroup.stats, {'1'}),
    ], all);
    expect(c.isOn(wrong), isFalse);
    expect(c.matching, {'4', '5'});
  });

  test('the same id in two groups is two choices', () {
    final topic = tag('slow', TagGroup.topics, {'1'});
    final c = TagChoices([topic, slow], allIds: all).toggle(topic);
    expect(c.isOn(slow), isFalse);
  });


  group('one place in the book', () {
    test('choosing a place keeps only its questions', () {
      expect(placed(const [], p4).matching, {'1', '2', '3'});
      expect(placed(const [], p4).place, p4);
      expect(placed().place, isNull);
    });

    test('a chapter keeps its questions that have no section', () => expect(placed(const [], c41).matching, contains('3')));

    test('choosing another place replaces the first', () {
      final c = placed(const [], p4).choosePlace(p5);
      expect(c.place, p5);
      expect(c.matching, {'4', '5'});
    });

    test('clearing the place matches everything again', () {
      expect(placed(const [], p4).choosePlace(null).matching, all);
    });

    test('a topic narrows the places', () {
      final c = placed([fire]);
      expect(c.count(p4), 0);
      expect(c.count(p5), 2);
      expect(c.idsFor(p5), {'4', '5'});
    });

    test('a place narrows the topics', () {
      final c = placed(const [], p4);
      expect(c.count(fire), 0);
      expect(c.idsFor(bonding), {'1', '2'});
      expect(c.count(bonding), c.idsFor(bonding).length);
    });

    test('a place counts as one choice in its group', () {
      expect(placed(const [], p4).chosenIn(TagGroup.book), 1);
      expect(placed().chosenIn(TagGroup.book), 0);
    });

    test('choosing a place unticks a topic with none there', () {
      final c = placed([fire], p4);
      expect(c.isOn(fire), isFalse);
      expect(c.matching, {'1', '2', '3'});
    });

    test('choosing a place keeps a topic that still has questions there', () {
      final c = placed([fire, bonding], p4);
      expect(c.isOn(bonding), isTrue);
      expect(c.isOn(fire), isFalse);
      expect(c.matching, {'1', '2'});
    });

    test('clear clears the place too', () {
      final c = placed([bonding], p4).clear();
      expect(c.place, isNull);
      expect(c.matching, all);
    });

    test('new tags keep the place by id, or drop it when it has gone', () {
      final newP4 = tag('book-4', TagGroup.book, {'1', '2'});
      final kept = placed(const [], p4).withTags([...tags, newP4, p5], all);
      expect(kept.place?.id, 'book-4');
      expect(kept.matching, {'1', '2'});
      final gone = placed(const [], p4).withTags([...tags, p5], all);
      expect(gone.place, isNull);
      expect(gone.matching, all);
      final emptied = placed(const [], p4).withTags([...tags, tag('book-4', TagGroup.book, {}), p5], all);
      expect(emptied.place, isNull);
    });

    test('new tags find a chapter or section place by id', () {
      final kept = placed(const [], s411).withTags([...tags, p4, p5], all);
      expect(kept.place?.id, 'book-411');
    });

    test('chosenTags lists the place first, then a whole topic by its own name', () {
      final c = placed([earthing], p4);
      expect(c.chosenTags.map((t) => t.id), ['book-4', 'earthing']);
      expect(c.chosenTitles, ['BOOK-4', 'EARTHING']);
    });

    test('narrower lists only children with questions', () {
      final c = placed([pme], c41); // pme has 2 and 3, so Section 411 (question 1) has none
      expect(c.narrower(c41).map((t) => t.id), ['book-415']);
      expect(placed().narrower(c41).map((t) => t.id), ['book-411', 'book-415']);
      expect(placed().narrower(c53), isEmpty);
    });

    test('canNarrow needs two rows with questions, or something chosen', () {
      final c = placed(const [], p5);
      expect(c.canNarrow(TagGroup.topics), isFalse); // only fire has questions in Part 5
      expect(c.toggle(fire).canNarrow(TagGroup.topics), isTrue);
      expect(placed().canNarrow(TagGroup.topics), isTrue);
      expect(placed().canNarrow(TagGroup.book), isTrue);
    });
  });

  test('random choices never find nothing', () {
    for (var seed = 0; seed < 300; seed++) {
      final rng = Random(seed);
      final ids = [for (var i = 0; i <= rng.nextInt(8); i++) '$i'];
      Set<String> some() => {
        for (final id in ids)
          if (rng.nextInt(3) == 0) id,
      };
      final rows = <Tag>[
        for (var i = 0; i < 3; i++)
          () {
            final kids = [for (var k = 0; k < 2; k++) tag('t$i$k', TagGroup.topics, some())];
            return tag('t$i', TagGroup.topics, {for (final k in kids) ...k.questionIds}, kids);
          }(),
        for (final g in [TagGroup.skills, TagGroup.difficulty, TagGroup.stats])
          for (var i = 0; i < 3; i++) tag('${g.name}$i', g, some()),
      ];
      final pickable = [
        for (final r in rows) ...[r, ...r.children],
      ];
      final sections = [for (var k = 0; k < 2; k++) tag('book-4$k', TagGroup.book, some())];
      final places = [
        tag('book-4', TagGroup.book, {for (final s in sections) ...s.questionIds, ...some()}, sections),
        tag('book-5', TagGroup.book, some()),
      ];
      final placeChoices = <Tag?>[null, ...places, ...sections];
      var c = TagChoices([...rows, ...places], allIds: ids.toSet());
      for (var step = 0; step < 30; step++) {
        if (rng.nextInt(4) == 0) {
          final p = placeChoices[rng.nextInt(placeChoices.length)];
          // Only places with questions under the other choices are offered.
          if (p == null || c.count(p) > 0) c = c.choosePlace(p);
        } else {
          c = c.toggle(pickable[rng.nextInt(pickable.length)]);
        }
        expect(c.matching, isNotEmpty, reason: 'seed $seed, step $step');
      }
    }
  });
}
