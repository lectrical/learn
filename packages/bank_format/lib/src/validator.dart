import 'issue.dart';
import 'models.dart';
import 'parser.dart';
import 'places.dart';
import 'source.dart';

/// Problems with a single question that don't need any files: text, answers,
/// difficulty and further learning links. Used by the parser and by the editor as you type.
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
  final find = q.find;
  if (find != null) {
    for (final k in find.keys) {
      if (!containsKey(q.question, k)) out.add('Key word not in the question: "$k"');
      // The Author area writes key words separated by commas.
      if (k.contains(',')) out.add('Key word can\'t contain a comma: "$k"');
    }
    final notHere = find.notHere;
    if (notHere != null && placeFromId(notHere) == null) out.add('Not here must be a place in the book: $notHere');
    final place = find.place;
    if (place != null && placeFromId(place) == null) out.add('Place must be a place in the book: $place');
  }
  for (final (i, link) in q.further.indexed) {
    final n = 'Link ${i + 1}';
    if (!linkTypes.contains(link.type)) out.add('$n: unknown type "${link.type}" (${linkTypes.join(' or ')})');
    if (link.title.trim().isEmpty) out.add('$n: title is empty');
    if (link.url.trim().isEmpty) {
      out.add('$n: address is empty');
    } else if (!isSafeLink(link.url)) {
      out.add('$n: address must start with https:// and have no user name or password');
    }
  }
  return out;
}

/// Whether [url] is safe to open from a public bank: https, a host, and no
/// user name or password in it.
bool isSafeLink(String url) {
  final uri = Uri.tryParse(url.trim());
  return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty && uri.userInfo.isEmpty;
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
