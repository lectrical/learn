import 'dart:math';

import 'package:bank_format/bank_format.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/data/progress_db.dart';
import 'package:lectrical_learn/modules/mcq/data/session_repository.dart';
import 'package:lectrical_learn/modules/mcq/data/stats_repository.dart';
import 'package:lectrical_learn/modules/mcq/engine/selection.dart';

import '../../../helpers/fixture_bank.dart';

late ProgressDb db;
late SessionRepository sessions;
late StatsRepository stats;
var now = DateTime.utc(2026, 11, 29, 9);

/// Sits a finished practice session over [questions], answering each one
/// right or wrong as given (null = unanswered).
Future<void> sit(Bank bank, List<(Question, bool?)> answers) async {
  final id = await sessions.start(
    mode: SessionMode.practice,
    bankId: bank.meta.id,
    title: 't',
    picked: [for (final (q, _) in answers) Picked(q, q.sectionId)],
  );
  final v = await sessions.load(id);
  for (var i = 0; i < answers.length; i++) {
    final right = answers[i].$2;
    if (right == null) continue;
    final c = v.snapshots[i].correctIndex;
    await sessions.answer(v.items[i].id, right ? c : 1 - c, timeMs: 1);
  }
  await sessions.finish(id);
  now = now.add(const Duration(minutes: 1));
}

void main() {
  setUp(() {
    db = ProgressDb(NativeDatabase.memory());
    sessions = SessionRepository(db, () => now, Random(1));
    stats = StatsRepository(db);
  });
  tearDown(() => db.close());

  test('coverage counts questions answered correctly at least once', () async {
    final bank = syntheticBank(perSection: 2);
    final qs = bank.allQuestions.toList();
    await sit(bank, [(qs[0], true), (qs[1], false), (qs[2], null)]);
    final s = await stats.forBank(bank);
    expect(s.total, 6);
    expect(s.seen, 2);
    expect(s.everCorrect, 1);
    expect(s.coverage, closeTo(1 / 6, 1e-9));
  });

  test('accuracy follows question\'s current section', () async {
    final bank = syntheticBank(perSection: 2);
    final q = bank.questionsBySection['a']!.first;
    await sit(bank, [(q, true)]);
    // Move the question from section a to b.
    final moved = Bank(
      meta: bank.meta,
      sections: bank.sections,
      questionsBySection: {
        'a': bank.questionsBySection['a']!.skip(1).toList(),
        'a-child': bank.questionsBySection['a-child']!,
        'b': [...bank.questionsBySection['b']!, q.copyWith(sectionId: 'b')],
      },
      tests: const [],
      folder: bank.folder,
    );
    final s = await stats.forBank(moved);
    expect(s.sections.firstWhere((x) => x.sectionId == 'b').answered, 1);
    expect(s.sections.firstWhere((x) => x.sectionId == 'a').answered, 0);
  });

  test('stats ignore questions no longer in bank', () async {
    final bank = syntheticBank(perSection: 2);
    final gone = const Question(
      id: 'q-deadbeef',
      sectionId: 'a',
      question: 'Removed',
      answers: [Answer(text: 'x', correct: true), Answer(text: 'y')],
    );
    await sit(bank, [(gone, true)]);
    final s = await stats.forBank(bank);
    expect(s.total, 6);
    expect(s.seen, 0);
    expect(s.everCorrect, 0);
    expect(s.sections.every((x) => x.answered == 0), isTrue);
  });

  test('weakest needs 5 answers and lists lowest first', () async {
    final bank = syntheticBank(perSection: 5);
    final a = bank.questionsBySection['a']!;
    final b = bank.questionsBySection['b']!;
    final ac = bank.questionsBySection['a-child']!;
    await sit(bank, [for (final q in a) (q, false)]); // a: 0 / 5
    await sit(bank, [for (final q in b) (q, true)]); // b: 5 / 5
    await sit(bank, [for (final q in ac.take(4)) (q, false)]); // a-child: only 4 answers
    final s = await stats.forBank(bank);
    expect(s.weakest.map((x) => x.sectionId), ['a', 'b']);
    expect(s.weakest.first.percent, 0);
  });

  test('unfinished practice counts', () async {
    final bank = syntheticBank(perSection: 2);
    final q = bank.allQuestions.first;
    final id = await sessions.start(mode: SessionMode.practice, bankId: 'synthetic', title: 't', picked: [Picked(q, 'a')]);
    final v = await sessions.load(id);
    await sessions.answer(v.items.first.id, v.snapshots.first.correctIndex, timeMs: 1);
    final s = await stats.forBank(bank);
    expect(s.seen, 1);
    expect(s.everCorrect, 1);
  });

  test('a corrected question is marked again', () async {
    final bank = syntheticBank(perSection: 1);
    final q = bank.questionsBySection['b']!.single;
    await sit(bank, [(q, true)]);
    final corrected = Bank(
      meta: bank.meta,
      sections: bank.sections,
      questionsBySection: {
        ...bank.questionsBySection,
        'b': [q.copyWith(answers: const [Answer(text: 'right'), Answer(text: 'wrong', correct: true)])],
      },
      tests: const [],
      folder: bank.folder,
    );
    final s = await stats.forBank(corrected);
    expect(s.seen, 1);
    expect(s.everCorrect, 0);
  });
}
