// Scans sometimes repeat pages, or put them out of order. A checked page starts
// `<!-- page N, printed page P -->`; P is the page number printed on it, or `none`.

final _heading = RegExp(r'^<!--\s*page\s+\d+,\s*printed page\s+(\S+)\s*-->$');

/// How alike two pages' words must be for a page to count as a repeat.
const repeatLikeness = 0.8;

/// The printed page number of a page, or null when it has none or no heading.
String? _printed(List<String> lines) {
  final printed = lines.isEmpty ? null : _heading.firstMatch(lines.first.trim())?[1];
  return printed == 'none' ? null : printed;
}

/// The page's words, without its heading.
Set<String> _words(List<String> lines) => {
  for (final line in lines.skip(1)) ...line.split(RegExp(r'\s+')).where((w) => w.isNotEmpty),
};

/// Shared words over all words: 1 for the same words, 0 for none in common.
double _likeness(Set<String> a, Set<String> b) {
  final all = a.union(b);
  return all.isEmpty ? 1 : a.intersection(b).length / all.length;
}

/// Page → the earlier page it repeats: one with the same printed page number and nearly
/// the same words ([repeatLikeness]). A page whose number clashes but whose words differ
/// is not a repeat (the number was probably misread). Pages with no number never are.
Map<int, int> repeatedPages(Map<int, List<String>> pages) {
  final firstWith = <String, int>{};
  final repeats = <int, int>{};
  for (final n in pages.keys.toList()..sort()) {
    final printed = _printed(pages[n]!);
    if (printed == null) continue;
    final earlier = firstWith[printed];
    if (earlier == null) {
      firstWith[printed] = n;
    } else if (_likeness(_words(pages[earlier]!), _words(pages[n]!)) >= repeatLikeness) {
      repeats[n] = earlier;
    }
  }
  return repeats;
}

/// [pages] without the ones in [repeatedPages].
Map<int, List<String>> dropRepeatedPages(Map<int, List<String>> pages) {
  final repeats = repeatedPages(pages);
  return {
    for (final n in pages.keys.toList()..sort())
      if (!repeats.containsKey(n)) n: pages[n]!,
  };
}

/// The pages in the order of the book: pages with a printed page number are put in that
/// number's order, in the places such pages hold; other pages stay where they are.
List<int> bookOrder(Map<int, List<String>> pages) {
  final scanOrder = pages.keys.toList()..sort();
  int? number(int page) => int.tryParse(_printed(pages[page]!) ?? '');
  final numbered = scanOrder.where((page) => number(page) != null).toList()
    ..sort((a, b) => number(a)!.compareTo(number(b)!));
  var next = 0;
  return [for (final page in scanOrder) number(page) == null ? page : numbered[next++]];
}
