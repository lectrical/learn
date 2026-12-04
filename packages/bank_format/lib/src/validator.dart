import 'issue.dart';
import 'models.dart';
import 'parser.dart';
import 'source.dart';

/// Problems with a single question that don't need any files: text, answers
/// and difficulty. Used by the parser and by the editor as you type.
List<String> questionProblems(Question q) {
  final out = <String>[];
  if (q.question.trim().isEmpty) out.add('Question text is empty');
  if (q.answers.length < 2) out.add('Needs at least 2 answers');
  if (q.answers.length > 6) out.add('No more than 6 answers');
  if (q.answers.any((a) => a.text.trim().isEmpty)) out.add('An answer is empty');
  final correct = q.answers.where((a) => a.correct).length;
  if (correct != 1) out.add('Needs exactly one correct answer (found $correct)');
  final d = q.difficulty;
  if (d != null && (d < 1 || d > 3)) out.add('Difficulty must be 1, 2 or 3');
  return out;
}

/// Every problem in the bank at [folder]. Empty means it is safe to publish.
Future<List<Issue>> validateBank(BankFileSource repo, String folder) async => (await loadBank(repo, folder)).issues;

/// Why [tags] can't be used in a bank with topics or skills. [find] looks up a
/// tag's definition by id.
List<String> tagProblems(List<String> tags, TagDef? Function(String id) find) => [
      for (final t in tags)
        if (find(t) case final def?) ...[
          if (def.children.isNotEmpty) 'Tag "$t" has smaller topics: use one of those',
        ] else
          'Unknown tag: $t',
    ];
