// Reading an amendment (a short document with new or changed regulations and
// definitions) and applying it to the book's regulations.
import 'reg_number.dart';
import 'split.dart';

/// What an amendment adds: regulations, and definitions for Part 2.
class Amendment {
  /// Such as `A3:2024`.
  final String label;
  final List<Regulation> regs;

  /// One definition per line, as printed.
  final List<String> definitions;

  const Amendment(this.label, this.regs, this.definitions);
}

final _pageNumber = RegExp(r'^\d+$');

/// Reads an amendment's pages. A contents page (one with a `CONTENTS` line) is left out.
/// Everything from the page with an `INDEX` line on is left out, and so are lines that are
/// only a page number. Definitions are the lines after a `DEFINITIONS` line, up to the next
/// `CHAPTER` or `PART` line.
Amendment readAmendment(Map<int, List<String>> pages, String label) {
  final kept = <int, List<String>>{};
  for (final page in pages.keys.toList()..sort()) {
    final lines = pages[page]!.map((l) => l.trim()).toList();
    if (lines.contains('CONTENTS')) continue;
    if (lines.contains('INDEX')) break;
    kept[page] = lines.where((l) => l.isNotEmpty && !_pageNumber.hasMatch(l)).toList();
  }

  final definitions = <String>[];
  var inDefinitions = false;
  for (final line in kept.values.expand((lines) => lines)) {
    if (line == 'DEFINITIONS') {
      inDefinitions = true;
    } else if (line.startsWith('CHAPTER') || line.startsWith('PART')) {
      inDefinitions = false;
    } else if (inDefinitions) {
      definitions.add(line);
    }
  }

  final regs = splitRegulations(kept).map((r) => r.withAmendment(label)).toList();
  return Amendment(label, regs, definitions);
}

/// The book's regulations with the amendment's put in: a regulation with the same number
/// is replaced, a new one goes in number order.
List<Regulation> applyAmendment(List<Regulation> regs, Amendment amendment) {
  final byNumber = {for (final r in regs) r.number: r};
  for (final r in amendment.regs) {
    byNumber[r.number] = r;
  }
  return byNumber.values.toList()..sort((a, b) => compareRegs(a.number, b.number));
}
