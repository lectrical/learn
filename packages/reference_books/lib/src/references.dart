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
final _reg = RegExp(r'(?<![\w.])\d{3}(?:\.\d+)+(?![\w.])');
final _table = RegExp(r'\bTable\s+(\d+[A-Za-z0-9]*(?:\.\d+)?)', caseSensitive: false);
final _definition = RegExp(r'\(Definitions\):\s*([^;]+)');

/// Reads what [reference] names. Only the parts after `BS 7671` count, so another document's
/// regulations are left out. A bare chapter, section, part or appendix names nothing, so a
/// question citing one never hides a regulation without a question.
Covered readReference(String reference) {
  final regs = <String>{};
  final tables = <String>{};
  final definitions = <String>{};
  for (final part in reference.split(';')) {
    final at = part.indexOf('BS 7671');
    if (at < 0) continue;
    final ours = part.substring(at + 'BS 7671'.length);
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
