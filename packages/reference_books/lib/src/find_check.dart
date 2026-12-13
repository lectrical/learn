import 'package:bank_format/bank_format.dart';

/// A question whose "How to find it" index word doesn't lead to its place.
class FindProblem {
  const FindProblem(this.questionId, this.reason);

  final String questionId;
  final String reason;
}

final _entryLine = RegExp(r'^(\s*)[-*]\s+(.*)$');
// A number, with the word before it when that says what it is ("Table 41.1", "Chap 41").
final _number = RegExp(r'\b(Table\s+|Chap(?:ter)?\.?\s+)?(\d{2,3})(?:\.\d+)*\b');

// A pointer to the book between an entry and its numbers: "Gadgets - Sec 443", or "Gadgets Sec 443" without
// the dash (only the book's capitalised short forms then, so "conductive part" keeps its last word).
final _pointer = RegExp(r'\s+-\s+(sec|chap|appx|part|table|reg)\b.*$', caseSensitive: false);
final _barePointer = RegExp(r'\s+(Sec|Chap|Appx)\b.*$');

/// The book's index from the text of its index pages: each entry (lower-cased)
/// and the places its numbers point to (a section like "411", or the chapter
/// of a table like "41").
///
/// Entries have up to three levels: a plain line, a line starting "- " under
/// it, and an indented "- " line under that. A heading with no numbers of its
/// own ends " -", which is not part of its name. A sub-entry is listed alone
/// and after each entry above it ("entry, sub-entry"), and its places count
/// for those entries too. Lines without numbers (such as "see …") add nothing.
///
/// A page read as a table has the entry in its first column and the numbers
/// after it; a row with an empty first column carries on the entry above.
Map<String, Set<String>> parseIndex(String text) {
  final index = <String, Set<String>>{};
  // The entries the current line sits under, from its main entry down, then the line's own.
  final chain = <String>[];

  void addPlaces(String numbers) {
    final places = {
      for (final n in _number.allMatches(numbers))
        if (n.group(1) != null || n.group(2)!.length == 3) n.group(2)!,
    };
    // Every run of levels down the chain: "dry", "indoor, dry", "indoor", "sprockets, indoor" and so on.
    for (var end = 1; end <= chain.length; end++) {
      for (var start = 0; start < end; start++) {
        index.putIfAbsent(chain.sublist(start, end).join(', '), () => {}).addAll(places);
      }
    }
  }

  for (var line in text.split('\n')) {
    if (line.trim().isEmpty || line.trimLeft().startsWith('<!--')) continue;
    if (line.trimLeft().startsWith('|')) {
      final cells = line.trim().split('|').map((c) => c.trim()).toList()
        ..removeAt(0)
        ..removeLast();
      if (cells.isEmpty || cells.every((c) => RegExp(r'^[-:]*$').hasMatch(c))) continue;
      final numbers = cells.skip(1).join(' ');
      if (cells.first.isEmpty) {
        if (chain.isNotEmpty && _number.hasMatch(numbers)) addPlaces(numbers);
        continue;
      }
      line = '${cells.first} $numbers';
    }
    final bullet = _entryLine.firstMatch(line);
    final level = bullet == null ? 0 : (bullet.group(1)!.length >= 2 ? 2 : 1);
    final body = bullet == null ? line.trim() : bullet.group(2)!;
    final first = _number.firstMatch(body);
    final name = _entryName(first == null ? body : body.substring(0, first.start));
    if (name.isEmpty) continue;
    while (chain.length > level) {
      chain.removeLast();
    }
    chain.add(name);
    if (first != null) addPlaces(body.substring(first.start));
  }
  index.removeWhere((_, places) => places.isEmpty);
  return index;
}

/// Where the index starts among the book's [pages], in order: the first page
/// whose first line (after the page's comment) is "INDEX". The contents also
/// list the index, but not as a page's first line. -1 when there is none.
int indexStartPage(List<String> pages) => pages.indexWhere((text) {
  final lines = text.split('\n').map((l) => l.trim());
  final first = lines.firstWhere((l) => l.isNotEmpty && !l.startsWith('<!--'), orElse: () => '');
  return RegExp(r'^\W*index\W*$', caseSensitive: false).hasMatch(first);
});

/// An entry's words, lower-cased, without a pointer, a "(see also …)" note, a closing dash or punctuation.
String _entryName(String s) => s
    .trim()
    .replaceAll(_pointer, '')
    .replaceAll(_barePointer, '')
    .replaceAll(RegExp(r'\s*\(see\b[^)]*\)', caseSensitive: false), '')
    .replaceAll(RegExp(r'(\s*-)+$'), '')
    .replaceAll(RegExp(r'[,;:.]+$'), '')
    .toLowerCase();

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
