import 'models.dart';

// Where a question sits in the book: its Part, chapter and section, read
// from its reference (`BS 7671 Reg 411.3.3` sits in Part 4, Chapter 41,
// Section 411).

/// A place in the book. In Part 7 there are no chapters, so a section such
/// as 701 stands in as the chapter and [section] is null.
class Place {
  const Place({required this.part, this.chapter, this.section});

  final String part;
  final String? chapter;
  final String? section;

  /// The most exact id: the section, else the chapter, else the Part.
  String get deepest => section ?? chapter ?? part;

  @override
  bool operator ==(Object other) =>
      other is Place && other.part == part && other.chapter == chapter && other.section == section;

  @override
  int get hashCode => Object.hash(part, chapter, section);

  @override
  String toString() => 'Place($part, $chapter, $section)';
}

// A regulation number: three digits, then one or more dotted parts.
final _reg = RegExp(r'(?<![\w.])(\d{3})(?:\.\d+)+(?!\w|\.\d)');
// A chapter's table, like `Table 41.1`. Appendix tables (`Table 4D1A`) don't match.
final _table = RegExp(r'\bTable\s+(\d{2})\.\d+\b', caseSensitive: false);
final _section = RegExp(r'\bSections?\s+(\d{3})\b', caseSensitive: false);
final _chapter = RegExp(r'\bChapters?\s+(\d{2})\b', caseSensitive: false);
final _part = RegExp(r'\bParts?\s+([1-8])\b', caseSensitive: false);
// The book's name as people write it: `BS 7671`, `BS7671`, `BS 7671:2018+A2:2022`.
final _book = RegExp(r'BS\s*7671(?::\d{4}(?:\+A\d+:\d{4})*)?', caseSensitive: false);
final _bare = RegExp(r'^\s*(?:Regs?|Regulations?|Table|Section|Chapter)\b', caseSensitive: false);

/// Where [reference] points, or null when it names no regulation, chapter
/// table, section, chapter or Part of the book. Parts are split by `;`; a part
/// naming only another document is skipped. A regulation wins; otherwise the
/// table, section or chapter named first; otherwise the Part (`Part 2`).
Place? placeOf(String? reference) {
  if (reference == null) return null;
  for (final part in reference.split(';')) {
    if (!_book.hasMatch(part) && !_bare.hasMatch(part)) continue;
    final ours = part.replaceAll(_book, ' ');
    final reg = _reg.firstMatch(ours);
    if (reg != null) return placeFromId(reg.group(1)!);
    final others = [
      for (final pattern in [_table, _section, _chapter]) ?pattern.firstMatch(ours),
    ]..sort((a, b) => a.start.compareTo(b.start));
    if (others.isNotEmpty) return placeFromId(others.first.group(1)!);
    final bookPart = _part.firstMatch(ours);
    if (bookPart != null) return placeFromId(bookPart.group(1)!);
  }
  return null;
}

/// The place an id names: a Part (`4`), a chapter (`41`) or a section
/// (`411`, or `701` in Part 7). Null for anything else.
Place? placeFromId(String id) {
  if (!RegExp(r'^\d{1,3}$').hasMatch(id)) return null;
  final part = id[0];
  if (id.length == 1) return Place(part: part);
  if (id.length == 2) return part == '7' ? null : Place(part: part, chapter: id);
  if (part == '7') return Place(part: part, chapter: id);
  return Place(part: part, chapter: id.substring(0, 2), section: id);
}

/// Where [q] sits: its `find.place` if it has one, else where its reference points.
Place? placeOfQuestion(Question q) {
  final own = q.find?.place;
  return own != null ? placeFromId(own) : placeOf(q.reference);
}

/// Whether [key] appears in [text] as whole words, whatever the case and
/// punctuation, and with or without a trailing 's.
bool containsKey(String text, String key) {
  final k = _words(key);
  return k.isNotEmpty && ' ${_words(text)} '.contains(' $k ');
}

/// [s] as the plain words key words are matched on: lower case, without a
/// trailing 's, split at anything that isn't a letter or digit ("RCD-protected"
/// is "rcd", "protected"). The validator and the highlighter both use this.
List<String> keyTokens(String s) => [
  for (final w in _words(s).split(' '))
    if (w.isNotEmpty) w,
];

String _words(String s) => s
    .toLowerCase()
    .replaceAll(RegExp(r"['\u2019]s\b"), '')
    .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
    .trim();
