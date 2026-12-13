// Compares the numbers in the proof-read pages with a second, separate reading of them.
//
//   dart run reference_books:compare_numbers <folder> "<name>"
//
// For every page with both <name>.checked/page-NNN.md and <name>.numbers/page-NNN.md,
// writes <name>.checked/page-NNN.mismatches.txt: one line per number that doesn't agree,
// as `"first" | "second" | line`. An empty file means they agree.
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:reference_books/reference_books.dart';

void main(List<String> arguments) {
  if (arguments.length != 2) {
    stderr.writeln('Usage: compare_numbers <folder> "<name>"');
    exitCode = 64;
    return;
  }
  final [folder, name] = arguments;
  final checkedDir = p.join(folder, '$name.checked');
  final checked = readCopy(checkedDir, extension: '.md');
  final numbers = readCopy(p.join(folder, '$name.numbers'), extension: '.md');

  var compared = 0;
  var total = 0;
  var pagesWithMismatches = 0;
  for (final page in checked.keys.toList()..sort()) {
    final second = numbers[page];
    if (second == null) continue;
    final mismatches = compareNumbers(checked[page]!.join('\n'), second.join('\n'));
    final list = mismatches.map((m) => '"${m.first}" | "${m.second}" | ${m.context}\n').join();
    File(p.join(checkedDir, 'page-${page.toString().padLeft(3, '0')}.mismatches.txt')).writeAsStringSync(list);
    compared++;
    total += mismatches.length;
    if (mismatches.isNotEmpty) pagesWithMismatches++;
  }
  stdout.writeln('$compared page(s) compared, $total mismatch(es) on $pagesWithMismatches page(s)');
}
