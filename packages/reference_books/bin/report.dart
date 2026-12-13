// Writes <name>.checked/report.md: where every page has got to.
//
//   dart run reference_books:report <folder> "<name>"
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:reference_books/reference_books.dart';

void main(List<String> arguments) {
  if (arguments.length != 2) {
    stderr.writeln('Usage: report <folder> "<name>"');
    exitCode = 64;
    return;
  }
  final [folder, name] = arguments;
  final report = renderReport(readStatus(folder, name));
  final file = File(p.join(folder, '$name.checked', 'report.md'));
  file.parent.createSync(recursive: true);
  file.writeAsStringSync(report);
  stdout.writeln(report.split('\n')[2]);
  stdout.writeln('written to ${file.path}');
}
