// Where each page has got to: its doubts, proof-read, number check and mismatches.
import 'dart:io';

import 'package:path/path.dart' as p;

/// The state of one page, read from the files in `<name>.combined`, `<name>.checked`
/// and `<name>.numbers`.
class PageStatus {
  final int page;

  /// The reading the combined page was built on.
  final String base;
  final int doubts;
  final int numberDoubts;

  /// `<name>.checked/page-NNN.md` exists.
  final bool proofRead;

  /// `<name>.numbers/page-NNN.md` exists.
  final bool numbersChecked;

  /// Lines in `<name>.checked/page-NNN.mismatches.txt`.
  final int mismatches;

  /// `<name>.checked/page-NNN.settled.txt` exists: every mismatch was decided from the page.
  final bool settled;

  const PageStatus({
    required this.page,
    required this.base,
    required this.doubts,
    required this.numberDoubts,
    required this.proofRead,
    required this.numbersChecked,
    required this.mismatches,
    required this.settled,
  });
}

final _combinedPage = RegExp(r'^page-(\d+)\.txt$');

List<String> _lines(File file) =>
    file.existsSync() ? file.readAsLinesSync().where((l) => l.trim().isNotEmpty).toList() : const [];

/// The state of every page in `<folder>/<name>.combined`, in page order.
List<PageStatus> readStatus(String folder, String name) {
  final combined = Directory(p.join(folder, '$name.combined'));
  final checked = p.join(folder, '$name.checked');
  final numbers = p.join(folder, '$name.numbers');
  final pages = <PageStatus>[];
  if (!combined.existsSync()) return pages;
  final numbersFound = <int>[];
  for (final file in combined.listSync().whereType<File>()) {
    final match = _combinedPage.firstMatch(p.basename(file.path));
    if (match != null) numbersFound.add(int.parse(match.group(1)!));
  }
  numbersFound.sort();
  for (final page in numbersFound) {
    final stem = 'page-${page.toString().padLeft(3, '0')}';
    final doubtLines = _lines(File(p.join(combined.path, '$stem.doubts.txt')));
    final baseLine = doubtLines.where((l) => l.startsWith('base: ')).firstOrNull;
    final doubts = doubtLines.where((l) => l.startsWith('line ')).toList();
    pages.add(
      PageStatus(
        page: page,
        base: baseLine == null ? '' : baseLine.substring('base: '.length),
        doubts: doubts.length,
        numberDoubts: doubts.where((l) => l.contains('[number]')).length,
        proofRead: File(p.join(checked, '$stem.md')).existsSync(),
        numbersChecked: File(p.join(numbers, '$stem.md')).existsSync(),
        mismatches: _lines(File(p.join(checked, '$stem.mismatches.txt'))).length,
        settled: File(p.join(checked, '$stem.settled.txt')).existsSync(),
      ),
    );
  }
  return pages;
}

/// The report as Markdown: a totals line, then one row per page.
String renderReport(List<PageStatus> pages) {
  String yes(bool value) => value ? 'yes' : 'no';
  final withMismatches = pages.where((s) => s.mismatches > 0);
  final totals =
      '${pages.length} page(s): '
      '${pages.fold(0, (n, s) => n + s.doubts)} doubt(s), '
      '${pages.fold(0, (n, s) => n + s.numberDoubts)} about numbers; '
      '${pages.where((s) => s.proofRead).length} proof-read; '
      '${pages.where((s) => s.numbersChecked).length} with numbers checked; '
      '${pages.fold(0, (n, s) => n + s.mismatches)} mismatch(es) on ${withMismatches.length} page(s); '
      '${withMismatches.where((s) => !s.settled).length} page(s) still to settle';
  final out = StringBuffer()
    ..writeln('# Reading report')
    ..writeln()
    ..writeln(totals)
    ..writeln()
    ..writeln('| Page | Base | Doubts | Number doubts | Proof-read | Numbers checked | Mismatches | Settled |')
    ..writeln('|---|---|---|---|---|---|---|---|');
  for (final s in pages) {
    final settled = s.mismatches == 0 ? '—' : yes(s.settled);
    out.writeln(
      '| ${s.page} | ${s.base} | ${s.doubts} | ${s.numberDoubts} | ${yes(s.proofRead)} | '
      '${yes(s.numbersChecked)} | ${s.mismatches} | $settled |',
    );
  }
  return out.toString();
}
