import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:reference_books/reference_books.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  test('reads every reading of a book by label', () {
    final folder = tempFolder();
    writePage(p.join(folder, 'Book.textlayer'), 1, 'layer one\nlayer two');
    writePage(p.join(folder, 'Book.text'), 1, 'windows one');
    writePage(p.join(folder, 'Book.tesseract'), 2, 'tesseract two');

    final book = readBook(folder, 'Book');

    expect(book.byLabel.keys, unorderedEquals(['layer', 'windows', 'tesseract']));
    expect(book.byLabel['layer']![1], ['layer one', 'layer two']);
    expect(book.byLabel['windows']![1], ['windows one']);
    expect(book.byLabel['tesseract']![2], ['tesseract two']);
    expect(book.byLabel['tesseract']![1], isNull);
  });

  test('reads damaged UTF-8 and Windows line endings', () {
    final folder = tempFolder();
    final file = File(p.join(folder, 'Book.text', 'page-001.txt'));
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync([0x31, 0x0D, 0x0A, 0xFF, 0x20, 0x20]);

    final lines = readCopy(p.join(folder, 'Book.text'))[1]!;

    expect(lines.first, '1');
    expect(lines.any((l) => l.contains('\r')), isFalse);
    expect(lines.last, isNot(endsWith(' ')));
  });

  test('reads another extension when asked', () {
    final folder = tempFolder();
    writePage(folder, 4, 'checked', extension: '.md');
    writePage(folder, 5, 'not this one');

    final pages = readCopy(folder, extension: '.md');

    expect(pages.keys, [4]);
  });

  test('a missing folder reads as no pages', () {
    expect(readCopy(p.join(tempFolder(), 'nothing')), isEmpty);
  });

  test('counts pages up to the highest found', () {
    final folder = tempFolder();
    writePage(p.join(folder, 'Book.text'), 3, 'three');
    writePage(p.join(folder, 'Book.tesseract'), 12, 'twelve');

    expect(readBook(folder, 'Book').pageCount, 12);
  });

  test('says when no copies exist', () {
    expect(() => readBook(tempFolder(), 'Book'), throwsStateError);
  });

  test('prefixes labels for the cross-check copy', () {
    final folder = tempFolder();
    writePage(p.join(folder, 'Other.text'), 1, 'windows');

    final book = readBook(folder, 'Other', labelPrefix: 'cross-');

    expect(book.byLabel.keys, ['cross-windows']);
  });
}
