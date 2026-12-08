// Splitting the book's pages into regulations.
import 'reg_number.dart';

/// One regulation: its number, the rest of its heading line, its text and its pages.
class Regulation {
  final String number;

  /// The rest of the line the number starts. May be empty.
  final String title;

  /// Every page its heading and text are on.
  final List<int> pages;

  /// The lines after the heading line, with blank lines left out.
  final List<String> lines;

  /// The amendment that added or changed it, such as `A3:2024`, or null.
  final String? amendment;

  const Regulation(this.number, this.title, this.pages, this.lines, {this.amendment});

  Regulation withAmendment(String label) => Regulation(number, title, pages, lines, amendment: label);
}

/// Splits [pages] (page number → lines) into regulations.
///
/// A line starting with a reg number is a possible heading. Real headings run in order
/// through the book; numbers that break the order are references in the text, the
/// contents or the index. So the longest run of possible headings in increasing order is
/// kept, and when two lines start with the same number the later one is taken as the
/// heading. Each regulation runs to the next heading, but stops before any page in
/// [stopPages] (where a part or appendix starts).
List<Regulation> splitRegulations(Map<int, List<String>> pages, {Set<int> stopPages = const {}}) {
  final pageNumbers = pages.keys.toList()..sort();

  final candidates = <({int page, int line, String number})>[];
  for (final page in pageNumbers) {
    final lines = pages[page]!;
    for (var i = 0; i < lines.length; i++) {
      final number = regAtStart(lines[i]);
      if (number != null) candidates.add((page: page, line: i, number: number));
    }
  }

  // The longest increasing run, by the patience method: tails[k] is the candidate that
  // ends the best run of length k + 1 found so far; before[] links each to the one ahead
  // of it in its run. A candidate equal to a tail replaces it, so the later one is kept.
  final tails = <int>[];
  final before = List<int>.filled(candidates.length, -1);
  for (var c = 0; c < candidates.length; c++) {
    var low = 0;
    var high = tails.length;
    while (low < high) {
      final mid = (low + high) ~/ 2;
      if (compareRegs(candidates[tails[mid]].number, candidates[c].number) >= 0) {
        high = mid;
      } else {
        low = mid + 1;
      }
    }
    if (low > 0) before[c] = tails[low - 1];
    if (low == tails.length) {
      tails.add(c);
    } else {
      tails[low] = c;
    }
  }
  final kept = <int>[];
  for (var c = tails.isEmpty ? -1 : tails.last; c >= 0; c = before[c]) {
    kept.add(c);
  }
  final headings = kept.reversed.map((c) => candidates[c]).toList();
  final headingAt = {for (final h in headings) (h.page, h.line)};

  final regulations = <Regulation>[];
  for (final heading in headings) {
    final title = pages[heading.page]![heading.line].trim().substring(heading.number.length).trim();
    final text = <String>[];
    final onPages = [heading.page];
    var startLine = heading.line + 1;
    var stop = false;
    for (final page in pageNumbers.skipWhile((p) => p < heading.page)) {
      if (page != heading.page && stopPages.contains(page)) break;
      final lines = pages[page]!;
      for (var i = page == heading.page ? startLine : 0; i < lines.length; i++) {
        if (headingAt.contains((page, i))) {
          stop = true;
          break;
        }
        if (lines[i].trim().isEmpty) continue;
        text.add(lines[i]);
        if (!onPages.contains(page)) onPages.add(page);
      }
      if (stop) break;
    }
    regulations.add(Regulation(heading.number, title, onPages, text));
  }
  return regulations;
}
