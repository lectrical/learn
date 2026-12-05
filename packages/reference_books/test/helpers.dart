import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// A new empty folder, deleted when the test ends.
String tempFolder() {
  final dir = Directory.systemTemp.createTempSync('reference_books_test_');
  addTearDown(() => dir.deleteSync(recursive: true));
  return dir.path;
}

/// Writes `page-NNN.txt` (or another [extension]) with [text] into [dir], making the folder if needed.
void writePage(String dir, int n, String text, {String extension = '.txt'}) {
  final file = File(p.join(dir, 'page-${n.toString().padLeft(3, '0')}$extension'));
  file.parent.createSync(recursive: true);
  file.writeAsStringSync(text);
}

/// Made-up text with [count] words, for pages that need to count as having text.
String words(int count, {String word = 'word'}) => List.filled(count, word).join(' ');
