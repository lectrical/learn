import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:reference_books/reference_books.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void write(String path, String text) {
  File(path)
    ..parent.createSync(recursive: true)
    ..writeAsStringSync(text);
}

void main() {
  late String folder;

  setUp(() {
    folder = tempFolder();
    final combined = p.join(folder, 'Book.combined');
    write(p.join(combined, 'page-001.txt'), 'one\n');
    write(
      p.join(combined, 'page-001.doubts.txt'),
      'base: layer\nline 1: "a" | layer "a" | windows "b"\n'
      'line 2: "0.4" [number] | layer "0.4" | windows "0.04"\n',
    );
    write(p.join(combined, 'page-002.txt'), 'two\n');
    write(p.join(combined, 'page-002.doubts.txt'), 'base: windows\n');
    final checked = p.join(folder, 'Book.checked');
    write(p.join(checked, 'page-001.md'), 'checked\n');
    write(p.join(folder, 'Book.numbers', 'page-001.md'), 'numbers\n');
    write(p.join(checked, 'page-001.mismatches.txt'), '"0.4" | "0.04" | Limit 0.4 s\n"16" | "" | | 16 |\n');
  });

  test('reads each page\'s state from the files', () {
    final pages = readStatus(folder, 'Book');

    expect(pages, hasLength(2));
    final first = pages.first;
    expect(first.page, 1);
    expect(first.base, 'layer');
    expect(first.doubts, 2);
    expect(first.numberDoubts, 1);
    expect(first.proofRead, isTrue);
    expect(first.numbersChecked, isTrue);
    expect(first.mismatches, 2);
    expect(first.settled, isFalse);
    expect(pages.last.proofRead, isFalse);
  });

  test('one row per page with totals', () {
    final report = renderReport(readStatus(folder, 'Book'));

    expect(report, contains('| 1 | layer | 2 | 1 | yes | yes | 2 | no |'));
    expect(report, contains('| 2 | windows | 0 | 0 | no | no | 0 | — |'));
    expect(
      report,
      contains(
        '2 page(s): 2 doubt(s), 1 about numbers; 1 proof-read; 1 with numbers checked; '
        '2 mismatch(es) on 1 page(s); 1 page(s) still to settle',
      ),
    );
  });

  test('marks pages settled when a settled note exists', () {
    write(p.join(folder, 'Book.checked', 'page-001.settled.txt'), '0.4: page says 0.4\n');

    final report = renderReport(readStatus(folder, 'Book'));

    expect(report, contains('| 1 | layer | 2 | 1 | yes | yes | 2 | yes |'));
    expect(report, contains('0 page(s) still to settle'));
  });
}
