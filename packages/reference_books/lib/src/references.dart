// Reading what a question's reference (`BS 7671 Reg 411.3.2.2`, `Table 41.1`,
// `Part 2 (Definitions): Earthing`) points to.

/// The regulations, tables and definitions a reference names.
class Covered {
  /// Regulation numbers, like `411.3.2.2`.
  final Set<String> regs;

  /// Table ids, like `Table 41.1` or `Table 4D1A`.
  final Set<String> tables;

  /// Part 2 definition terms, as written in the reference.
  final Set<String> definitions;

  const Covered(this.regs, this.tables, this.definitions);
}

// A BS 7671 regulation number: three digits, then one or more dotted parts. Chapter, section and
// table numbers are shorter, so they never match.
// A full stop after one (the end of a sentence) is allowed.
final _reg = RegExp(r'(?<![\w.])\d{3}(?:\.\d+)+(?!\w|\.\d)');
final _table = RegExp(r'\bTable\s+(\d+[A-Za-z0-9]*(?:\.\d+)?)', caseSensitive: false);
final _definition = RegExp(r'\(Definitions\):\s*([^;]+)');
// The book's name as people write it, with any edition after it: `BS 7671`, `BS7671`,
// `bs 7671`, `BS 7671:2018+A2:2022`.
final _book = RegExp(r'BS\s*7671(?::\d{4}(?:\+A\d+:\d{4})*)?', caseSensitive: false);
final _bare = RegExp(r'^\s*(?:Regs?|Regulations?|Table|Part|Section|Chapter|Appendix)\b', caseSensitive: false);

/// Reads what [reference] names, part by part (parts are split by `;`). A part counts when it
/// names the book anywhere (`Reg 411.3.2 of BS 7671`), or when it starts like `Reg 411.3.2` with
/// the book left unsaid; a part naming only another document is left out. A bare chapter, section, part or appendix names nothing,
/// so a question citing one never hides a regulation without a question.
Covered readReference(String reference) {
  final regs = <String>{};
  final tables = <String>{};
  final definitions = <String>{};
  for (final part in reference.split(';')) {
    final String ours;
    if (_book.hasMatch(part)) {
      ours = part.replaceAll(_book, ' ');
    } else if (_bare.hasMatch(part)) {
      ours = part; // `Reg 411.3.2`, with the book left unsaid
    } else {
      continue; // another document, like `ESQCR 2002 Reg 9(4)`
    }
    final definition = _definition.firstMatch(ours);
    if (definition != null) {
      definitions.add(definition.group(1)!.trim());
      continue;
    }
    for (final m in _table.allMatches(ours)) {
      tables.add('Table ${m.group(1)!.toUpperCase()}');
    }
    final withoutTables = ours.replaceAll(_table, '');
    regs.addAll(_reg.allMatches(withoutTables).map((m) => m.group(0)!));
  }
  return Covered(regs, tables, definitions);
}
