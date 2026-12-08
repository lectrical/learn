// Reading a book's text copies: one file per page, in one folder per reading.
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// The folder ending for each reading, and the label it is known by.
const readingFolders = {'layer': '.textlayer', 'windows': '.text', 'tesseract': '.tesseract'};

/// Every label in priority order: the main copy's readings, then the cross-check copy's.
const readingPriority = ['layer', 'windows', 'tesseract', 'cross-windows', 'cross-tesseract'];

final _pageFile = RegExp(r'^page-(\d+)');

/// Reads every `page-NNN<extension>` file in [dir], by page number. Each page is a list of
/// lines with line ends and trailing spaces removed. Bad UTF-8 is read as best it can be.
/// A missing folder gives no pages.
Map<int, List<String>> readCopy(String dir, {String extension = '.txt'}) {
  final folder = Directory(dir);
  if (!folder.existsSync()) return {};
  final pages = <int, List<String>>{};
  for (final file in folder.listSync().whereType<File>()) {
    final name = p.basename(file.path);
    final match = _pageFile.firstMatch(name);
    if (match == null || name != 'page-${match.group(1)}$extension') continue;
    final text = utf8.decode(file.readAsBytesSync(), allowMalformed: true).replaceAll('\r', '');
    final lines = text.split('\n').map((l) => l.trimRight()).toList();
    while (lines.isNotEmpty && lines.last.isEmpty) {
      lines.removeLast();
    }
    pages[int.parse(match.group(1)!)] = lines;
  }
  return pages;
}

/// All the readings of one book.
class BookReadings {
  /// The highest page number any reading has.
  final int pageCount;

  /// Label (such as `windows`) → page number → lines.
  final Map<String, Map<int, List<String>>> byLabel;

  const BookReadings(this.pageCount, this.byLabel);
}

/// Reads `<name>.textlayer`, `<name>.text` and `<name>.tesseract` in [folder]. Labels get
/// [labelPrefix] in front (`cross-` for the cross-check copy). Throws a [StateError] when
/// none of them has any pages.
BookReadings readBook(String folder, String name, {String labelPrefix = ''}) {
  final byLabel = <String, Map<int, List<String>>>{};
  var pageCount = 0;
  readingFolders.forEach((label, ending) {
    final pages = readCopy(p.join(folder, '$name$ending'));
    if (pages.isEmpty) return;
    byLabel['$labelPrefix$label'] = pages;
    for (final page in pages.keys) {
      if (page > pageCount) pageCount = page;
    }
  });
  if (byLabel.isEmpty) throw StateError('No text copies found for $name');
  return BookReadings(pageCount, byLabel);
}
