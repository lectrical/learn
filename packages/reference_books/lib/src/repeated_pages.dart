// Scans sometimes repeat pages. A checked page starts `<!-- page N, printed page P -->`;
// a later page with the same printed page number P is a repeat.

final _heading = RegExp(r'^<!--\s*page\s+\d+,\s*printed page\s+(\S+)\s*-->$');

/// [pages] without any page whose printed page number appeared on an earlier page.
/// Pages with no heading, or printed page `none`, are always kept.
Map<int, List<String>> dropRepeatedPages(Map<int, List<String>> pages) {
  final seen = <String>{};
  final kept = <int, List<String>>{};
  for (final n in pages.keys.toList()..sort()) {
    final lines = pages[n]!;
    final printed = lines.isEmpty ? null : _heading.firstMatch(lines.first.trim())?[1];
    if (printed != null && printed != 'none' && !seen.add(printed)) continue;
    kept[n] = lines;
  }
  return kept;
}
