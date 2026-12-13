// Checks a bank's "How to find it" index words against the book's index: each must be an
// entry in the index, and lead to the question's place.
//
//   dart run reference_books:find_check <bank folder>
//
// Reads the index pages from reference-materials/BS 7671.checked/ (found from here or a folder
// above): from the page with the INDEX heading to the last page. Prints `q-xxxxxxxx: <reason>`
// for each problem, never the book's text. Exits with 1 when there are problems, 64 when used
// wrongly.
import 'dart:io';

import 'package:bank_format/bank_format.dart';
import 'package:path/path.dart' as p;
import 'package:reference_books/reference_books.dart';

const usage = 'Usage: find_check <bank folder>';

Future<void> main(List<String> arguments) async {
  if (arguments.length != 1) {
    stderr.writeln(usage);
    exitCode = 64;
    return;
  }
  final bankPath = arguments.single;
  final checked = _checkedFolder();
  if (checked == null) {
    stderr.writeln('No reference-materials/BS 7671.checked here or above: it is only in the main checkout');
    exitCode = 1;
    return;
  }
  final pages = checked.listSync().whereType<File>().where((f) => RegExp(r'page-\d+\.md$').hasMatch(f.path)).toList()
    ..sort((a, b) => _pageNumber(a).compareTo(_pageNumber(b)));
  final start = pages.indexWhere(
    (f) => f.readAsLinesSync().any((l) => RegExp(r'^\W*index\W*$', caseSensitive: false).hasMatch(l)),
  );
  if (start < 0) {
    stderr.writeln('No INDEX page in ${checked.path}');
    exitCode = 1;
    return;
  }
  final index = parseIndex([for (final f in pages.sublist(start)) f.readAsStringSync()].join('\n'));

  final loaded = await loadBank(DirectorySource(p.dirname(bankPath)), p.basename(bankPath));
  final bank = loaded.bank;
  if (bank == null) {
    stderr.writeln('Could not read the bank at $bankPath');
    exitCode = 1;
    return;
  }
  final problems = checkIndexWords(index, bank.allQuestions);
  for (final problem in problems) {
    stdout.writeln('${problem.questionId}: ${problem.reason}');
  }
  final withWord = bank.allQuestions.where((q) => q.find?.index != null).length;
  stdout.writeln('${index.length} index entries; $withWord questions with an index word, ${problems.length} problems');
  if (problems.isNotEmpty) exitCode = 1;
}

int _pageNumber(File f) => int.parse(RegExp(r'page-(\d+)\.md$').firstMatch(f.path)!.group(1)!);

Directory? _checkedFolder() {
  var dir = Directory.current.absolute;
  while (true) {
    final candidate = Directory(p.join(dir.path, 'reference-materials', 'BS 7671.checked'));
    if (candidate.existsSync()) return candidate;
    final parent = dir.parent;
    if (parent.path == dir.path) return null;
    dir = parent;
  }
}
