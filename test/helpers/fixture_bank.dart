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
