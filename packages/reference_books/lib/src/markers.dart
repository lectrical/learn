// Finding where parts and appendices start, and the captions of tables and figures.

final _part = RegExp(r'^PART\s*(\d+)(?:\s*$|\s+[-–—])');
final _appendix = RegExp(r'^#*\s*APPENDIX\s*(\d+)\s*(?:$|[(.\-–—]|[A-Z]{2,}\b)');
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

/// `Appendix 4` → its pages, in book [order]: from the first page (after the contents) with
/// an `APPENDIX 4` heading to the page before the next appendix starts, or to the end of
/// [order] for the last one. A heading is `APPENDIX 4` alone or followed by `(`, `.`, a dash
/// or a word in capitals (`NOT USED`); a sentence that starts with it doesn't count.
Map<String, List<int>> findAppendices(Map<int, List<String>> pages, List<int> order) {
  final starts = <int, int>{}; // appendix number → its place in order
  for (var i = 0; i < order.length; i++) {
    if (order[i] < firstBodyPage) continue;
    for (final line in pages[order[i]] ?? const <String>[]) {
      final match = _appendix.firstMatch(line.trim());
      if (match != null) starts.putIfAbsent(int.parse(match.group(1)!), () => i);
    }
  }
  final ordered = starts.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
  return {
    for (var i = 0; i < ordered.length; i++)
      'Appendix ${ordered[i].key}': order.sublist(
        ordered[i].value,
        i + 1 < ordered.length ? ordered[i + 1].value : order.length,
      ),
  };
}

final _index = RegExp(r'^#*\s*INDEX$');

/// The first page in book [order] (after the contents) headed `INDEX`, or null.
int? findIndexPage(Map<int, List<String>> pages, List<int> order) {
  for (final page in order) {
    if (page < firstBodyPage) continue;
    if ((pages[page] ?? const <String>[]).any((line) => _index.hasMatch(line.trim()))) return page;
  }
  return null;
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
