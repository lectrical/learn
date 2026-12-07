// Writing the regulations out as Markdown files, one per chapter, with an index.
import 'dart:convert';

import 'markers.dart';
import 'reg_number.dart';
import 'split.dart';

String _pages(List<int> pages) =>
    pages.length == 1 ? 'page ${pages.first}' : 'pages ${pages.first}–${pages.last}';

/// File name → content for every file of the book's `.regs` folder:
/// - one Markdown file per chapter (`41.md`), or per section for Part 7 (`701.md`);
/// - `part-2-definitions.md`: the definitions pages (from Part 2's first page to the page
///   before Part 3's) and any definitions an amendment added;
/// - `index.json`: every regulation, table, figure and appendix with its pages.
Map<String, String> renderBook({
  required String name,
  required int pageCount,
  required Map<int, List<String>> pages,
  required List<Regulation> regs,
  required Map<int, int> parts,
  required Map<String, List<int>> appendices,
  required Map<String, Caption> tables,
  required Map<String, Caption> figures,
  List<String> amendmentDefinitions = const [],
  String amendmentName = '',
  Map<String, int> checked = const {},
}) {
  final chapters = <String, StringBuffer>{};
  for (final reg in regs) {
    final file = chapterFile(reg.number);
    final out = chapters.putIfAbsent(file, () {
      final number = file.substring(0, file.length - '.md'.length);
      return StringBuffer('# ${number.length == 3 ? 'Section' : 'Chapter'} $number\n');
    });
    final title = reg.title.isEmpty ? '' : ' ${reg.title}';
    // An amendment's regulations carry the amendment's own page numbers, not the book's.
    final note = reg.amendment == null
        ? '(${_pages(reg.pages)})'
        : '(${reg.amendment}, ${_pages(reg.pages)} of the amendment)';
    out.write('\n## ${reg.number}$title  $note\n');
    for (final line in reg.lines) {
      out.write('$line\n');
    }
  }
  final files = {for (final entry in chapters.entries) entry.key: entry.value.toString()};

  final definitions = StringBuffer();
  final first = parts[2];
  final next = parts[3];
  if (first != null && next != null) {
    for (var page = first; page < next; page++) {
      definitions.write('\n## Page $page\n');
      for (final line in pages[page] ?? const <String>[]) {
        definitions.write('$line\n');
      }
    }
  }
  if (amendmentDefinitions.isNotEmpty) {
    definitions.write('\n## $amendmentName\n');
    for (final line in amendmentDefinitions) {
      definitions.write('$line\n');
    }
  }
  if (definitions.isNotEmpty) files['part-2-definitions.md'] = '# Part 2 Definitions\n$definitions';

  Map<String, Object> caption(Caption c) => {'title': c.title, 'pages': c.pages};
  files['index.json'] = '${const JsonEncoder.withIndent('  ').convert({
    'book': name,
    'pages': pageCount,
    'regs': {
      for (final r in regs)
        r.number: {
          'title': r.title,
          'pages': r.amendment == null ? r.pages : <int>[],
          'file': chapterFile(r.number),
          if (r.amendment != null) 'amendment': r.amendment,
          if (r.amendment != null) 'amendmentPages': r.pages,
        },
    },
    'tables': {for (final c in tables.values) c.id: caption(c)},
    'figures': {for (final c in figures.values) c.id: caption(c)},
    'appendices': {for (final entry in appendices.entries) entry.key: {'pages': entry.value}},
    'checked': checked,
  })}\n';
  return files;
}
