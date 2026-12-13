import 'package:bank_format/bank_format.dart';

/// The bank_format package's fixture repo: bank `bs7671` with sections
/// part-4 (1 question) → part-4-ads (2 questions), and part-6 (1 question).
const fixtureRepoPath = 'packages/bank_format/test/fixtures/good_repo';

Future<Bank> fixtureBank() async => (await loadBank(DirectorySource(fixtureRepoPath), 'banks/bs7671')).bank!;

/// A bank built in code with [perSection] numbered questions in each of the
/// sections `a` → `a-child`, and `b`.
Bank syntheticBank({int perSection = 5}) {
  Question q(String section, int i, {int? difficulty, List<String> tags = const []}) => Question(
        id: 'q-${section.hashCode.toUnsigned(16).toRadixString(16).padLeft(4, '0')}${i.toRadixString(16).padLeft(4, '0')}',
        sectionId: section,
        question: '$section question $i',
        answers: const [Answer(text: 'right', correct: true), Answer(text: 'wrong')],
        difficulty: difficulty,
        tags: tags,
      );
  return Bank(
    meta: const BankMeta(id: 'synthetic', title: 'Synthetic'),
    sections: const [
      SectionDef(id: 'a', title: 'A', file: 'a.yaml', children: [SectionDef(id: 'a-child', title: 'A child', file: 'ac.yaml')]),
      SectionDef(id: 'b', title: 'B', file: 'b.yaml'),
    ],
    questionsBySection: {
      'a': [for (var i = 0; i < perSection; i++) q('a', i, difficulty: i.isEven ? 1 : 3, tags: i == 0 ? ['earthing'] : const [])],
      'a-child': [for (var i = 0; i < perSection; i++) q('a-child', i, tags: i == 1 ? ['rcd'] : const [])],
      'b': [for (var i = 0; i < perSection; i++) q('b', i)],
    },
    tests: const [],
    folder: 'banks/synthetic',
  );
}

/// A bank `placed` whose questions sit in Chapters 41, 43, 46, 52 and 53, with
/// an outline in which 433 is confused with 533. The first question has a
/// find note.
Bank placedBank() {
  const refs = ['411.3.3', '433.1.1', '461.1', '523.1', '533.1.1', '537.2.1'];
  return Bank(
    meta: const BankMeta(id: 'placed', title: 'Placed'),
    sections: const [SectionDef(id: 'all', title: 'All', file: 'all.yaml')],
    questionsBySection: {
      'all': [
        for (final (i, r) in refs.indexed)
          Question(
            id: 'q-5000000$i',
            sectionId: 'all',
            question: i == 0 ? 'Mobile equipment used outdoors needs which RCD?' : 'Question about $r',
            answers: const [Answer(text: 'right', correct: true), Answer(text: 'wrong')],
            hint: 'Author hint $i',
            reference: 'BS 7671 Reg $r',
            find: i == 0
                ? const FindNote(
                    keys: ['mobile equipment', 'outdoors'],
                    why: 'Chapter 41 says when extra protection is needed.',
                    notHere: '531',
                    notHereWhy: 'Section 531 is about choosing the device.',
                    index: 'Socket-outlets',
                  )
                : null,
          ),
      ],
    },
    tests: const [],
    folder: 'banks/placed',
    book: const [
      BookEntry(id: '4', title: 'Protection for safety', children: [
        BookEntry(id: '41', title: 'Protection against electric shock'),
        BookEntry(id: '43', title: 'Protection against overcurrent', children: [
          BookEntry(id: '433', title: 'Overload', confusedWith: ['533']),
        ]),
      ]),
      BookEntry(id: '5', title: 'Selection and erection', children: [
        BookEntry(id: '53', title: 'Switchgear', children: [BookEntry(id: '533', title: 'Overcurrent devices')]),
      ]),
    ],
    guide: const [
      GuideRule(title: 'Part 4 or Part 5?', text: 'Part 4 says what to achieve.', places: ['43', '53']),
    ],
  );
}

/// [placedBank] plus questions placed only at Chapter 42 (no section), at
/// Section 701 in Part 7 (no chapters there), and only at Part 8.
Bank placedLevelsBank() {
  final b = placedBank();
  Question q(String id, {String? reference, String? place}) => Question(
    id: id,
    sectionId: 'all',
    question: 'Question $id',
    answers: const [Answer(text: 'right', correct: true), Answer(text: 'wrong')],
    reference: reference,
    find: place == null ? null : FindNote(place: place),
  );
  return Bank(
    meta: b.meta,
    sections: b.sections,
    questionsBySection: {
      'all': [
        ...b.allQuestions,
        q('q-5000000a', reference: 'BS 7671 Chapter 42'),
        q('q-5000000b', reference: 'BS 7671 Reg 701.410.3'),
        q('q-5000000c', place: '8'),
      ],
    },
    tests: const [],
    folder: b.folder,
    book: b.book,
    guide: b.guide,
  );
}
