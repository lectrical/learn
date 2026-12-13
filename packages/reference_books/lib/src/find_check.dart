import 'package:bank_format/bank_format.dart';

/// A question whose "How to find it" index word doesn't lead to its place.
class FindProblem {
  const FindProblem(this.questionId, this.reason);

  final String questionId;
  final String reason;
}

final _entryLine = RegExp(r'^(\s*)[-*]\s+(.*)$');
final _number = RegExp(r'\b(Table\s+)?(\d{2,3})(?:\.\d+)*\b');

/// The book's index from the text of its index pages: each entry (lower-cased)
/// and the places its numbers point to (a section like "411", or the chapter
/// of a table like "41"). A sub-entry (an indented line) is listed both alone
/// and as "entry, sub-entry", and its places count for its entry too. Lines
/// without numbers (such as "see …") are left out.
Map<String, Set<String>> parseIndex(String text) {
  final index = <String, Set<String>>{};
  String? parent;
  for (final line in text.split('\n')) {
    final m = _entryLine.firstMatch(line);
    if (m == null) continue;
    final indented = m.group(1)!.length >= 2;
    final body = m.group(2)!;
    final first = _number.firstMatch(body);
    final name = (first == null ? body : body.substring(0, first.start)).trim().replaceAll(RegExp(r'[,;:.]+$'), '').toLowerCase();
    if (!indented) parent = name;
    if (name.isEmpty || first == null) continue;
    final places = {
      for (final n in _number.allMatches(body))
        if (n.group(1) != null || n.group(2)!.length == 3) n.group(2)!,
    };
    if (places.isEmpty) continue;
    index.putIfAbsent(name, () => {}).addAll(places);
    if (indented && parent != null && parent.isNotEmpty) {
      index.putIfAbsent('$parent, $name', () => {}).addAll(places);
      index.putIfAbsent(parent, () => {}).addAll(places);
    }
  }
  return index;
}

/// The questions whose `find.index` isn't an entry in [index], or whose entry
/// leads nowhere near the question's place. Questions with no index word, or
/// no place, are not checked.
List<FindProblem> checkIndexWords(Map<String, Set<String>> index, Iterable<Question> questions) {
  final out = <FindProblem>[];
  for (final q in questions) {
    final word = q.find?.index?.trim();
    final place = placeOfQuestion(q)?.deepest;
    if (word == null || word.isEmpty || place == null) continue;
    final places = index[word.toLowerCase()];
    if (places == null) {
      out.add(FindProblem(q.id, 'Index word "$word" is not in the index'));
    } else if (!places.any((p) => p.startsWith(place) || place.startsWith(p))) {
      final listed = places.toList()..sort((a, b) => int.parse(a).compareTo(int.parse(b)));
      out.add(FindProblem(q.id, 'Index word "$word" leads to ${listed.join(', ')}, not $place'));
    }
  }
  return out;
}
