// Matching the pages of two scans of the same book, which drift apart by a few pages.
import 'copies.dart';

final _word = RegExp(r'[a-z0-9]{4,}');
final _letter = RegExp(r'[a-z]');
final _reg = RegExp(r'\d{3}(?:\.\d+)+');

/// The words of four or more characters (with at least one letter) and the reg numbers
/// on a page, taking every reading of it together.
Set<String> _fingerprint(BookReadings book, int page) {
  final found = <String>{};
  for (final pages in book.byLabel.values) {
    for (final line in pages[page] ?? const <String>[]) {
      final lower = line.toLowerCase();
      found.addAll(_word.allMatches(lower).map((m) => m[0]!).where(_letter.hasMatch));
      found.addAll(_reg.allMatches(lower).map((m) => m[0]!));
    }
  }
  return found;
}

/// Main page → cross-check page. Each main page is compared with the cross-check pages
/// up to [window] pages either side; the one sharing the largest share of words wins,
/// the nearer one on a tie. A page whose best share is below [minScore], or that has no
/// words, is left out.
Map<int, int> mapPages(BookReadings main, BookReadings cross, {int window = 8, double minScore = 0.25}) {
  final crossPrints = <int, Set<String>>{};
  Set<String> crossPrint(int page) => crossPrints.putIfAbsent(page, () => _fingerprint(cross, page));

  final map = <int, int>{};
  for (var page = 1; page <= main.pageCount; page++) {
    final mine = _fingerprint(main, page);
    if (mine.isEmpty) continue;
    int? best;
    var bestScore = 0.0;
    for (var distance = 0; distance <= window; distance++) {
      for (final other in {page - distance, page + distance}) {
        if (other < 1 || other > cross.pageCount) continue;
        final theirs = crossPrint(other);
        if (theirs.isEmpty) continue;
        final shared = mine.intersection(theirs).length;
        final score = shared / (mine.length + theirs.length - shared);
        if (score > bestScore) {
          best = other;
          bestScore = score;
        }
      }
    }
    if (best != null && bestScore >= minScore) map[page] = best;
  }
  return map;
}
