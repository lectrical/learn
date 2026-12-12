import 'dart:math';

import 'package:bank_format/bank_format.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/data/answer_log.dart';
import 'package:lectrical_learn/modules/mcq/data/progress_db.dart';
import 'package:lectrical_learn/modules/mcq/data/session_repository.dart';
import 'package:lectrical_learn/modules/mcq/engine/place_choices.dart';
import 'package:lectrical_learn/modules/mcq/engine/selection.dart';

late ProgressDb db;
late SessionRepository sessions;
late DateTime now;

Question question(String id, List<String> answers, {int correct = 0}) => Question(
  id: id,
  sectionId: 's',
  question: id,
  answers: [for (var i = 0; i < answers.length; i++) Answer(text: answers[i], correct: i == correct)],
);

Bank bankOf(List<Question> questions) => Bank(
  meta: const BankMeta(id: 'b', title: 'B'),
  sections: const [SectionDef(id: 's', title: 'S', file: 's.yaml')],
  questionsBySection: {'s': questions},
  tests: const [],
  folder: 'banks/b',
);

final q1 = question('q1', ['16 A', '10 A', '6 A'], correct: 1);
final q2 = question('q2', ['a', 'b']);
final bank = bankOf([q1, q2]);

Future<AnswerLog> log([Bank? b]) => AnswerLogRepository(db).forBank(b ?? bank);

Future<SessionView> begin(List<Question> questions, {SessionMode mode = SessionMode.practice}) async {
  final id = await sessions.start(
    mode: mode,
    bankId: 'b',
    title: 't',
    picked: [for (final q in questions) Picked(q, 's')],
  );
  return sessions.load(id);
}

/// Picks the answer with [text] for item [i].
Future<void> pick(SessionView v, int i, String text, {int timeMs = 1000}) =>
    sessions.answer(v.items[i].id, v.snapshots[i].answers.indexOf(text), timeMs: timeMs);

void main() {
  setUp(() {
    db = ProgressDb(NativeDatabase.memory());
    now = DateTime.utc(2026, 12, 3, 9);
    sessions = SessionRepository(db, () => now, Random(1));
  });
  tearDown(() => db.close());

  test('a chapter pick is logged with the answer', () async {
    final placed = [
      for (final (i, r) in ['433.1', '533.1', '411.1', '461.1'].indexed)
        question('q-p$i', ['a', 'b']).copyWith(reference: () => 'BS 7671 Reg $r'),
    ];
    final b = bankOf(placed);
    final id = await sessions.start(
      mode: SessionMode.practice,
      bankId: 'b',
      title: 't',
      picked: [Picked(placed.first, 's')],
      bank: b,
      drill: PlaceDrill.chapterAndSection,
    );
    final v = await sessions.load(id);
    await sessions.pickChapter(v.items[0].id, '53');
    await sessions.pickSection(v.items[0].id, '433');
    await sessions.useHintStep(v.items[0].id);
    await pick(v, 0, 'a');
    final a = (await log(b)).answers.single;
    expect(a.chapterPick!.chosen, '53');
    expect(a.chapterPick!.correct, '43');
    expect(a.chapterPick!.right, isFalse);
    expect(a.chapterPick!.offered, v.snapshots[0].chapterStep!.choices);
    expect(a.sectionPick!.right, isTrue);
    expect(a.hintSteps, 1);
  });

  test('old answers have no picks', () async {
    final v = await begin([q1]);
    await pick(v, 0, '10 A');
    final a = (await log()).answers.single;
    expect((a.chapterPick, a.sectionPick, a.hintSteps), (null, null, 0));
  });

  test('finished sessions and unfinished practice count; unfinished mocks do not', () async {
    var v = await begin([q1]);
    await pick(v, 0, '10 A');
    expect((await log()).answers, hasLength(1));
    await sessions.finish(v.session.id);
    expect((await log()).answers, hasLength(1));
    v = await begin([q1], mode: SessionMode.mock);
    await pick(v, 0, '6 A');
    expect((await log()).answers, hasLength(1));
    await sessions.finish(v.session.id);
    expect((await log()).answers, hasLength(2));
  });

  test('a blank mock answer is not counted', () async {
    final v = await begin([q1, q2], mode: SessionMode.mock);
    await pick(v, 0, '10 A');
    await sessions.finish(v.session.id);
    expect((await log()).answers.map((a) => a.questionId), ['q1']);
  });

  test('another bank\'s answers are not counted', () async {
    final v = await begin([q1]);
    await pick(v, 0, '10 A');
    final other = Bank(
      meta: const BankMeta(id: 'other', title: 'O'),
      sections: bank.sections,
      questionsBySection: bank.questionsBySection,
      tests: const [],
      folder: 'banks/other',
    );
    expect((await log(other)).answers, isEmpty);
  });

  test('a corrected question re-marks old answers', () async {
    final v = await begin([q1]);
    await pick(v, 0, '10 A');
    expect((await log()).answers.single.correct, isTrue);
    final corrected = bankOf([
      question('q1', ['16 A', '10 A', '6 A']),
    ]);
    expect((await log(corrected)).answers.single.correct, isFalse);
  });

  test('an answer whose text has gone is left out', () async {
    final v = await begin([q1]);
    await pick(v, 0, '10 A');
    expect(
      (await log(
        bankOf([
          question('q1', ['16 A', '20 A']),
        ]),
      )).answers,
      isEmpty,
    );
  });

  test('an answer that could be either of two is left out', () async {
    final v = await begin([q1]);
    await pick(v, 0, '10 A');
    expect(
      (await log(
        bankOf([
          question('q1', ['10 A', '10 A']),
        ]),
      )).answers,
      isEmpty,
    );
  });

  test('a deleted question is left out', () async {
    final v = await begin([q1]);
    await pick(v, 0, '10 A');
    expect((await log(bankOf([q2]))).answers, isEmpty);
  });

  test('a right answer with a hint is right', () async {
    final v = await begin([q1]);
    await sessions.useHint(v.items.first.id);
    await pick(v, 0, '10 A');
    final a = (await log()).answers.single;
    expect(a.correct, isTrue);
    expect(a.hintUsed, isTrue);
  });

  test('only practice answers of up to 5 minutes are timed', () async {
    var v = await begin([
      q1,
      q2,
      question('q3', ['a', 'b']),
    ]);
    await pick(v, 0, '10 A', timeMs: 300000);
    await pick(v, 1, 'a', timeMs: 300001);
    await sessions.finish(v.session.id);
    final mock = await begin([q1], mode: SessionMode.mock);
    await pick(mock, 0, '10 A', timeMs: 5000);
    await sessions.finish(mock.session.id);
    expect((await log()).answers.map((a) => a.timeMs), [300000, null, null]);
  });

  test('a mock keeps the first answer picked', () async {
    final v = await begin([q1], mode: SessionMode.mock);
    await pick(v, 0, '10 A');
    await pick(v, 0, '6 A');
    await sessions.finish(v.session.id);
    final a = (await log()).answers.single;
    expect(a.firstText, '10 A');
    expect(a.chosenText, '6 A');
  });

  test('old answers use the finish time, then the start time', () async {
    final v = await begin([q1]);
    await pick(v, 0, '10 A');
    await (db.update(db.sessionItems)).write(const SessionItemsCompanion(answeredAt: Value(null)));
    expect((await log()).answers.single.at.toUtc(), DateTime.utc(2026, 12, 3, 9));
    now = DateTime.utc(2026, 12, 3, 10);
    await sessions.finish(v.session.id);
    expect((await log()).answers.single.at.toUtc(), DateTime.utc(2026, 12, 3, 10));
  });

  test('oldest first, then by position', () async {
    final v = await begin([q1, q2]);
    await pick(v, 1, 'a');
    await pick(v, 0, '10 A'); // same time: position decides
    await sessions.finish(v.session.id);
    now = now.subtract(const Duration(days: 1));
    final earlier = await begin([q2]);
    await pick(earlier, 0, 'b');
    final all = (await log()).answers;
    expect(all.map((a) => '${a.questionId} ${a.chosenText}'), ['q2 b', 'q1 10 A', 'q2 a']);
    expect((await log()).forQuestion('q2').map((a) => a.chosenText), ['b', 'a']);
    expect((await log()).forQuestions({'q1'}).single.chosenText, '10 A');
    expect((await log()).forQuestion('nope'), isEmpty);
  });
}
