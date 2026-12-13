import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/data/answer_log.dart';
import 'package:lectrical_learn/modules/mcq/data/session_repository.dart';
import 'package:lectrical_learn/modules/mcq/tags/stats_tags.dart';
import 'package:lectrical_learn/modules/mcq/tags/tag.dart';

import 'tags_helpers.dart';

/// The questions [id] covers, from [answers], in a bank of q1 and q2.
Set<String> covered(String id, List<LoggedAnswer> answers, {Set<String> bookmarked = const {}}) {
  final bank = tagBank([tq('q1'), tq('q2')]);
  return const StatsTags().tags(bank, AnswerLog(answers), bookmarked).firstWhere((t) => t.id == id).questionIds;
}

bool often(String marks) => covered('often-wrong', run('q1', marks)).contains('q1');
bool same(String marks) => covered('same-mistake', run('q1', marks)).contains('q1');
bool wrongLast(String marks) => covered('wrong-last-time', run('q1', marks)).contains('q1');

/// [n] other timed answers of 10 seconds each, then one to q1.
bool slow(int n, int timeMs) => covered('slow', [
  for (var i = 0; i < n; i++) ans('q2', 'right', timeMs: 10000),
  ans('q1', 'right', timeMs: timeMs),
]).contains('q1');

void main() {
  test('the stats tags, in order', () {
    final tags = const StatsTags().tags(tagBank([tq('q1')]), AnswerLog(const []), const {});
    expect(tags.map((t) => t.title), [
      'Often wrong',
      'Wrong last time',
      'Same mistake',
      'Slow',
      'Needed a hint',
      'Hard to find',
      'Not seen yet',
      'Bookmarked',
    ]);
    expect(tags.every((t) => t.group == TagGroup.stats), isTrue);
  });

  test('often wrong: at least 2 of the last 3', () {
    expect(often('w'), isFalse);
    expect(often('ww'), isTrue);
    expect(often('rrw'), isFalse);
    expect(often('wrw'), isTrue);
    expect(often('wwr'), isTrue);
    expect(often('wwrr'), isFalse); // only one wrong in the last three
    expect(often('wrrw'), isFalse);
  });

  test('wrong last time: the latest answer only', () {
    expect(wrongLast('rw'), isTrue);
    expect(wrongLast('wr'), isFalse);
    expect(wrongLast(''.padLeft(1, 'r')), isFalse);
  });

  test('same mistake: the same wrong answer twice in the last 5', () {
    expect(same('w'), isFalse);
    expect(same('ww'), isTrue);
    expect(same('wo'), isFalse);
    expect(same('wrrrw'), isTrue);
    expect(same('wrrrrw'), isFalse); // the first is sixth back
    expect(same('rr'), isFalse); // the same right answer is no mistake
  });

  test('slow: at least twice the usual time, once there are 20 timed answers', () {
    expect(slow(18, 60000), isFalse); // 19 timed answers in all
    expect(slow(19, 60000), isTrue); // 20
    expect(slow(40, 20000), isTrue); // exactly twice
    expect(slow(40, 19999), isFalse);
  });

  test('slow: usual time comes from the last 100 timed answers', () {
    // 150 old slow answers, then 99 quick ones: usual is quick.
    final answers = [
      for (var i = 0; i < 150; i++) ans('q2', 'right', timeMs: 100000),
      for (var i = 0; i < 99; i++) ans('q2', 'right', timeMs: 10000),
      ans('q1', 'right', timeMs: 30000),
    ];
    expect(covered('slow', answers), {'q1'});
  });

  test('slow: the latest timed answer decides, and untimed ones are skipped', () {
    final base = [for (var i = 0; i < 30; i++) ans('q2', 'right', timeMs: 10000)];
    expect(covered('slow', [...base, ans('q1', 'right', timeMs: 50000), ans('q1', 'right', timeMs: 5000)]), isEmpty);
    expect(covered('slow', [...base, ans('q1', 'right', timeMs: 50000), ans('q1', 'right')]), {'q1'});
  });

  test('needed a hint: the latest answer only', () {
    expect(covered('needed-hint', [ans('q1', 'right', hint: true)]), {'q1'});
    expect(covered('needed-hint', [ans('q1', 'right', hint: true), ans('q1', 'right')]), isEmpty);
  });

  test('not seen yet and bookmarked', () {
    expect(covered('not-seen', run('q1', 'w')), {'q2'});
    expect(covered('bookmarked', const [], bookmarked: {'q2', 'gone'}), {'q2'});
  });

  test('a question never answered is only not seen yet', () {
    for (final t in const StatsTags().tags(tagBank([tq('q1')]), AnswerLog(const []), const {})) {
      expect(t.questionIds.isNotEmpty, t.id == 'not-seen', reason: t.id);
    }
  });

  LoggedAnswer placed(String id, {required bool chapterRight, bool? sectionRight}) => LoggedAnswer(
    questionId: id,
    sessionId: 'x',
    mode: SessionMode.practice,
    chosenText: 'right',
    correct: true,
    at: DateTime.utc(2025),
    chapterPick: PlacePick(chosen: chapterRight ? '43' : '53', correct: '43', offered: const ['43', '53']),
    sectionPick: sectionRight == null
        ? null
        : PlacePick(chosen: sectionRight ? '433' : '533', correct: '433', offered: const ['433', '533']),
  );

  test('hard to find covers a wrong place last time', () {
    expect(covered('hard-to-find', [placed('q1', chapterRight: false)]), {'q1'});
    expect(covered('hard-to-find', [placed('q1', chapterRight: true, sectionRight: false)]), {'q1'});
    // An answer without picks doesn't count: the latest one with picks does.
    expect(covered('hard-to-find', [placed('q1', chapterRight: false), ...run('q1', 'r')]), {'q1'});
  });

  test('a right place last time is not hard to find', () {
    expect(covered('hard-to-find', [placed('q1', chapterRight: true, sectionRight: true)]), isEmpty);
    expect(covered('hard-to-find', run('q1', 'w')), isEmpty);
  });
}
