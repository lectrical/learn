// Finding where parts and appendices start, and the captions of tables and figures.

final _part = RegExp(r'^PART\s*(\d+)(?:\s*$|\s+[-–—])');
final _appendix = RegExp(r'^APPENDIX\s*(\d+)');
final _table = RegExp(r'^(?:TABLE|Table)\s*([0-9]+[A-Z0-9]*(?:\.[0-9A-Z]+)*)(.*)$');
final _figure = RegExp(r'^(?:\[Figure:\s*)?(?:Fig\.?|Figure)\s*([0-9]+[A-Z0-9]*(?:\.[0-9A-Z]+)*)(.*)$');
final _separator = RegExp(r'^\s*[-–—:.]');

/// Pages before this are the contents, which name every part.
const firstBodyPage = 15;

List<int> _sorted(Iterable<int> pages) => pages.toList()..sort();

/// Part number → the first page (from [firstBodyPage] on) with a line naming it:
/// `PART 2` alone, or `PART 4 - PROTECTION FOR SAFETY`. Lines such as `PART 1: …` are
/// headings in the model forms, so they don't count.
Map<int, int> findParts(Map<int, List<String>> pages) {
  final parts = <int, int>{};
  for (final page in _sorted(pages.keys)) {
    if (page < firstBodyPage) continue;
    for (final line in pages[page]!) {
      final match = _part.firstMatch(line.trim());
      if (match != null) parts.putIfAbsent(int.parse(match.group(1)!), () => page);
    }
  }
  return parts;
}

/// `Appendix 4` → its pages: from the first page with a line starting `APPENDIX 4` to the
/// page before the next appendix starts, or to [pageCount] for the last one.
Map<String, List<int>> findAppendices(Map<int, List<String>> pages, int pageCount) {
  final starts = <int, int>{}; // appendix number → first page
  for (final page in _sorted(pages.keys)) {
    for (final line in pages[page]!) {
      final match = _appendix.firstMatch(line.trim());
      if (match != null) starts.putIfAbsent(int.parse(match.group(1)!), () => page);
    }
  }
  final ordered = starts.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
  final appendices = <String, List<int>>{};
  for (var i = 0; i < ordered.length; i++) {
    final last = i + 1 < ordered.length ? ordered[i + 1].value - 1 : pageCount;
    appendices['Appendix ${ordered[i].key}'] = [for (var page = ordered[i].value; page <= last; page++) page];
  }
  return appendices;
}

/// A table or figure: its number, its title, and every page a line starts with it.
class Caption {
  /// `Table 41.1` or `Fig 702.1`.
  final String id;
  final String title;
  final List<int> pages;

  const Caption(this.id, this.title, this.pages);
}

/// Tables (`kind: 'table'`) or figures (`kind: 'figure'`) by id. A line starting with
/// `TABLE 41.6`, `Fig 702.1`, `Figure 712.2` or the proof-read marker `[Figure: Fig 702.1`
/// adds its page. The title is the rest of the line when it follows a dash, colon or
/// full stop (a caption); the first one found is kept. A line like `Table 41.1 gives …`
/// adds the page but no title.
Map<String, Caption> findCaptions(Map<int, List<String>> pages, {required String kind}) {
  final pattern = kind == 'table' ? _table : _figure;
  final prefix = kind == 'table' ? 'Table' : 'Fig';
  final titles = <String, String>{};
  final found = <String, List<int>>{};
  for (final page in _sorted(pages.keys)) {
    for (final line in pages[page]!) {
      final match = pattern.firstMatch(line.trim());
      if (match == null) continue;
      final id = '$prefix ${match.group(1)}';
      final onPages = found.putIfAbsent(id, () => []);
      if (!onPages.contains(page)) onPages.add(page);
      final rest = match.group(2)!;
      if ((titles[id] ?? '').isEmpty && _separator.hasMatch(rest)) {
        var title = rest.replaceFirst(RegExp(r'^[\s\-–—:.]+'), '').trim();
        if (title.endsWith(']')) title = title.substring(0, title.length - 1).trim();
        titles[id] = title;
      }
    }
  }
  return {for (final id in found.keys) id: Caption(id, titles[id] ?? '', found[id]!)};
}
