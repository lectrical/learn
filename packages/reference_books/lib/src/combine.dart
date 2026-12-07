// Comparing several readings of one page word by word, voting on each word, and listing
// every place they disagree.
import 'dart:typed_data';

import 'copies.dart';

/// For each word of [base], the index of the matching word in [other], or null.
///
/// Words that are the same in both are matched first (the longest run of matches in
/// order). Between two matches, if both sides have the same number of words left over,
/// they are paired one to one: that is where one reading says `0.4` and the other `0.04`.
List<int?> alignTokens(List<String> base, List<String> other) {
  final n = base.length;
  final m = other.length;
  final result = List<int?>.filled(n, null);
  if (n == 0 || m == 0) return result;

  // longest[i * (m + 1) + j] = how many words match in order from base[i] and other[j] on.
  final longest = Uint32List((n + 1) * (m + 1));
  for (var i = n - 1; i >= 0; i--) {
    for (var j = m - 1; j >= 0; j--) {
      final here = i * (m + 1) + j;
      if (base[i] == other[j]) {
        longest[here] = longest[here + m + 2] + 1;
      } else {
        final down = longest[here + m + 1];
        final right = longest[here + 1];
        longest[here] = down >= right ? down : right;
      }
    }
  }

  final matches = <(int, int)>[];
  var i = 0;
  var j = 0;
  while (i < n && j < m) {
    if (base[i] == other[j]) {
      matches.add((i, j));
      i++;
      j++;
    } else if (longest[(i + 1) * (m + 1) + j] >= longest[i * (m + 1) + j + 1]) {
      i++;
    } else {
      j++;
    }
  }

  var lastBase = -1;
  var lastOther = -1;
  for (final (matchBase, matchOther) in [...matches, (n, m)]) {
    final gap = matchBase - lastBase - 1;
    if (gap > 0 && gap == matchOther - lastOther - 1) {
      for (var k = 1; k <= gap; k++) {
        result[lastBase + k] = lastOther + k;
      }
    }
    if (matchBase < n) result[matchBase] = matchOther;
    lastBase = matchBase;
    lastOther = matchOther;
  }
  return result;
}

/// One place where the readings of a page don't all say the same thing.
class Doubt {
  /// The line of the combined page it is on, counting from 1.
  final int line;

  /// What the vote chose.
  final String chosen;

  /// What each reading said, by label, in priority order.
  final Map<String, String> readings;

  /// True when any reading has a digit in it: numbers matter most.
  final bool number;

  const Doubt(this.line, this.chosen, this.readings, this.number);
}

/// A page made from all its readings.
class CombinedPage {
  final List<String> lines;
  final List<Doubt> doubts;

  /// The label of the reading whose lines and word order were kept, or '' for an empty page.
  final String base;

  const CombinedPage(this.lines, this.doubts, this.base);
}

final _digit = RegExp(r'\d');
final _space = RegExp(r'\s+');

List<String> _tokens(String line) => line.split(_space).where((w) => w.isNotEmpty).toList();

/// Labels in priority order; any label not in [readingPriority] comes last.
List<String> _inPriority(Iterable<String> labels) {
  int rank(String label) {
    final i = readingPriority.indexOf(label);
    return i < 0 ? readingPriority.length : i;
  }

  return labels.toList()
    ..sort((a, b) {
      final byRank = rank(a).compareTo(rank(b));
      return byRank != 0 ? byRank : a.compareTo(b);
    });
}

/// Combines the readings of one page (label → lines).
///
/// The base is the first reading in priority order with 20 or more words, or failing
/// that the one with the most words. Its lines and word order are kept; each of its words
/// is replaced by the word most readings agree on, ties going to the higher priority.
/// Every word where the readings aren't all the same becomes a [Doubt], and so does every
/// number that some reading has no partner for.
CombinedPage combinePage(Map<String, List<String>> readings) {
  final labels = _inPriority(readings.keys);
  final tokens = {for (final label in labels) label: readings[label]!.expand(_tokens).toList()};

  String? base;
  for (final label in labels) {
    if (tokens[label]!.length >= 20) {
      base = label;
      break;
    }
  }
  if (base == null) {
    for (final label in labels) {
      if (tokens[label]!.isNotEmpty && (base == null || tokens[label]!.length > tokens[base]!.length)) base = label;
    }
  }
  if (base == null) return const CombinedPage([], [], '');

  final baseTokens = tokens[base]!;
  final alignments = {
    for (final label in labels)
      if (label != base) label: alignTokens(baseTokens, tokens[label]!),
  };

  final readingsWithWords = labels.where((label) => tokens[label]!.isNotEmpty).length;
  final lines = <String>[];
  final doubts = <Doubt>[];
  var index = 0;
  for (final line in readings[base]!) {
    final words = <String>[];
    for (final _ in _tokens(line)) {
      final said = <String, String>{};
      for (final label in labels) {
        if (label == base) {
          said[label] = baseTokens[index];
        } else {
          final match = alignments[label]![index];
          if (match != null) said[label] = tokens[label]![match];
        }
      }
      final counts = <String, int>{};
      for (final word in said.values) {
        counts[word] = (counts[word] ?? 0) + 1;
      }
      // The first word in priority order with the highest count wins.
      var chosen = said.values.first;
      for (final word in said.values) {
        if (counts[word]! > counts[chosen]!) chosen = word;
      }
      words.add(chosen);
      // A number that some reading has no partner for is doubted too: on a table read in
      // another order, that is where a misread hides.
      final unmatchedNumber = _digit.hasMatch(baseTokens[index]) && said.length < readingsWithWords;
      if (counts.length > 1 || unmatchedNumber) {
        doubts.add(Doubt(lines.length + 1, chosen, said, said.values.any(_digit.hasMatch)));
      }
      index++;
    }
    lines.add(words.join(' '));
  }
  return CombinedPage(lines, doubts, base);
}
