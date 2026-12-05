// Combines every reading of a book, page by page, voting on each word.
//
//   dart run reference_books:combine <folder> --main "<book>" [--cross "<book>"] --out "<name>"
//
// Reads <book>.textlayer, <book>.text and <book>.tesseract in <folder> for the main copy
// and, if given, the cross-check copy (a separate scan of the same book). Writes
// <folder>/<name>.combined/:
//   page-NNN.txt         the combined page
//   page-NNN.doubts.txt  which reading was the base, then every word the readings disagree on
//   pagemap.json         main page → cross-check page
// Exits with 64 when used wrongly and 1 when the main copy has no readings.
import 'dart:convert';
import 'dart:io';

import 'package:args/args.dart';
import 'package:path/path.dart' as p;
import 'package:reference_books/reference_books.dart';

const usage = 'Usage: combine <folder> --main "<book>" [--cross "<book>"] --out "<name>"';

void main(List<String> arguments) {
  final parser = ArgParser()
    ..addOption('main', help: 'The main copy: its pages are the ones written.')
    ..addOption('cross', help: 'A separate scan of the same book, used as extra readings.')
    ..addOption('out', help: 'The name for the output folder: <name>.combined.');
  final ArgResults args;
  try {
    args = parser.parse(arguments);
  } on FormatException catch (e) {
    stderr.writeln('${e.message}\n$usage');
    exitCode = 64;
    return;
  }
  final mainName = args.option('main');
  final crossName = args.option('cross');
  final outName = args.option('out');
  if (args.rest.length != 1 || mainName == null || outName == null) {
    stderr.writeln('$usage\n${parser.usage}');
    exitCode = 64;
    return;
  }
  final folder = args.rest.single;

  final BookReadings main;
  final BookReadings? cross;
  try {
    main = readBook(folder, mainName);
    cross = crossName == null ? null : readBook(folder, crossName, labelPrefix: 'cross-');
  } on StateError catch (e) {
    stderr.writeln(e.message);
    exitCode = 1;
    return;
  }
  final pageMap = cross == null ? <int, int>{} : mapPages(main, cross);

  final out = Directory(p.join(folder, '$outName.combined'))..createSync(recursive: true);
  var doubtCount = 0;
  var numberCount = 0;
  for (var page = 1; page <= main.pageCount; page++) {
    final readings = <String, List<String>>{
      for (final entry in main.byLabel.entries)
        if (entry.value[page] != null) entry.key: entry.value[page]!,
    };
    final crossPage = pageMap[page];
    if (cross != null && crossPage != null) {
      for (final entry in cross.byLabel.entries) {
        if (entry.value[crossPage] != null) readings[entry.key] = entry.value[crossPage]!;
      }
    }
    final combined = combinePage(readings);
    doubtCount += combined.doubts.length;
    numberCount += combined.doubts.where((d) => d.number).length;

    final name = 'page-${page.toString().padLeft(3, '0')}';
    File(p.join(out.path, '$name.txt')).writeAsStringSync(combined.lines.map((l) => '$l\n').join());
    final doubts = StringBuffer('base: ${combined.base}\n');
    for (final doubt in combined.doubts) {
      doubts.write('line ${doubt.line}: "${doubt.chosen}"${doubt.number ? ' [number]' : ''}');
      doubt.readings.forEach((label, word) => doubts.write(' | $label "$word"'));
      doubts.write('\n');
    }
    File(p.join(out.path, '$name.doubts.txt')).writeAsStringSync(doubts.toString());
  }

  File(p.join(out.path, 'pagemap.json')).writeAsStringSync(
    const JsonEncoder.withIndent('  ').convert({
      'main': mainName,
      'cross': crossName,
      'pages': {for (final entry in pageMap.entries) '${entry.key}': entry.value},
    }),
  );
  final matched = crossName == null ? '' : ', ${pageMap.length} matched with $crossName';
  stdout.writeln('${main.pageCount} page(s)$matched, $doubtCount doubt(s), $numberCount about numbers');
  stdout.writeln('written to ${out.path}');
}
