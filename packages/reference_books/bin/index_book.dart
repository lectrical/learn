// Splits the checked book into regulations and writes them with an index.
//
//   dart run reference_books:index_book <folder> "<name>" [--amendment "<book>"] [--label A3:2024]
//
// Reads the proof-read pages in <folder>/<name>.checked and, if given, an amendment's
// text layer in <folder>/<book>.textlayer. Pages the scan repeats are left out (and named),
// pages are taken in printed-page order, and the index at the back is left out.
// Writes <folder>/<name>.regs: one Markdown file per chapter (per section for Part 7),
// part-2-definitions.md and index.json. Old *.md
// files and index.json there are removed first; nothing else is touched.
// Exits with 64 when used wrongly and 1 when there is nothing to read.
import 'dart:io';

import 'package:args/args.dart';
import 'package:path/path.dart' as p;
import 'package:reference_books/reference_books.dart';

const usage = 'Usage: index_book <folder> "<name>" [--amendment "<book>"] [--label A3:2024]';

final _comment = RegExp(r'^<!--.*-->$');

void main(List<String> arguments) {
  final parser = ArgParser()
    ..addOption('amendment', help: 'A book whose text layer holds an amendment to apply.')
    ..addOption('label', defaultsTo: 'A3:2024', help: 'How amended regulations are marked.');
  final ArgResults args;
  try {
    args = parser.parse(arguments);
  } on FormatException catch (e) {
    stderr.writeln('${e.message}\n$usage');
    exitCode = 64;
    return;
  }
  if (args.rest.length != 2) {
    stderr.writeln('$usage\n${parser.usage}');
    exitCode = 64;
    return;
  }
  final [folder, name] = args.rest;

  final checkedDir = p.join(folder, '$name.checked');
  final copy = readCopy(checkedDir, extension: '.md');
  if (copy.isEmpty) {
    stderr.writeln('No checked pages in $checkedDir');
    exitCode = 1;
    return;
  }
  repeatedPages(copy).forEach((page, earlier) => stdout.writeln('left out page $page: it repeats page $earlier'));
  final kept = dropRepeatedPages(copy);
  final order = bookOrder(kept);
  final allPages = kept.map(
    (page, lines) => MapEntry(page, lines.where((l) => !_comment.hasMatch(l.trim())).toList()),
  );
  final pageCount = allPages.keys.reduce((a, b) => a > b ? a : b);

  // The index at the back names regulations too, so everything from it on is left out.
  final indexPage = findIndexPage(allPages, order);
  final body = indexPage == null ? order : order.sublist(0, order.indexOf(indexPage));
  final pages = {for (final page in body) page: allPages[page]!};

  final parts = findParts(pages);
  final appendices = findAppendices(pages, body);
  final stopPages = {...parts.values, ...appendices.values.map((pages) => pages.first)};
  var regs = splitRegulations(pages, stopPages: stopPages);

  var definitions = <String>[];
  final label = args.option('label')!;
  final amendmentBook = args.option('amendment');
  if (amendmentBook != null) {
    final amendmentDir = p.join(folder, '$amendmentBook.textlayer');
    final amendmentPages = readCopy(amendmentDir);
    if (amendmentPages.isEmpty) {
      stderr.writeln('No text in $amendmentDir: run tool/text_layer.sh for it first');
      exitCode = 1;
      return;
    }
    final amendment = readAmendment(amendmentPages, label);
    regs = applyAmendment(regs, amendment);
    definitions = amendment.definitions;
  }

  final tables = findCaptions(pages, kind: 'table');
  final figures = findCaptions(pages, kind: 'figure');
  final status = readStatus(folder, name);
  final files = renderBook(
    name: name,
    pageCount: pageCount,
    pages: pages,
    regs: regs,
    parts: parts,
    appendices: appendices,
    tables: tables,
    figures: figures,
    amendmentDefinitions: definitions,
    amendmentName: 'Amendment ${label.substring(1)}',
    checked: {
      'pages': pages.length,
      'numbersChecked': status.where((s) => s.numbersChecked).length,
      'pagesWithMismatches': status.where((s) => s.mismatches > 0).length,
      'stillToSettle': status.where((s) => s.mismatches > 0 && !s.settled).length,
    },
  );

  final out = Directory(p.join(folder, '$name.regs'))..createSync(recursive: true);
  for (final file in out.listSync().whereType<File>()) {
    final base = p.basename(file.path);
    if (base.endsWith('.md') || base == 'index.json') file.deleteSync();
  }
  files.forEach((file, content) => File(p.join(out.path, file)).writeAsStringSync(content));

  stdout.writeln('${regs.length} regulation(s), ${tables.length} table(s), ${figures.length} figure(s), '
      '${appendices.length} appendix(es)');
  stdout.writeln('written to ${out.path}');
}
