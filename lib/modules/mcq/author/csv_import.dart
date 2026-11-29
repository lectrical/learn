import 'dart:convert';
import 'dart:io';

import 'package:bank_format/bank_format.dart';
import 'package:csv/csv.dart';
import 'package:path/path.dart' as p;

import 'bank_editor.dart';
import 'image_import.dart';

class CsvImportResult {
  const CsvImportResult(this.added, this.errors);

  final int added;

  /// One line per skipped row, e.g. `Row 3: unknown section "x"`.
  final List<String> errors;
}

const csvHeader = ['section', 'question', 'a', 'b', 'c', 'd', 'e', 'f', 'correct', 'hint', 'explanation', 'reference', 'tags', 'image'];

/// Adds questions from a spreadsheet saved as CSV. Rows with problems are
/// skipped and reported; the rest are added.
///
/// Columns: section (id or title), question, answers a–f (c–f may be blank),
/// correct (a letter), hint, explanation, reference, tags (separated by `;`),
/// image (a file path, copied into the bank).
Future<CsvImportResult> importCsv(BankEditor editor, String folder, String csvText) async {
  final rows = csv.decode(csvText.replaceAll('\r\n', '\n'));
  if (rows.isEmpty || rows.first.map((c) => '$c'.trim().toLowerCase()).join(',') != csvHeader.join(',')) {
    return CsvImportResult(0, ['The first row must be: ${csvHeader.join(',')}']);
  }
  final loaded = await editor.load(folder);
  if (loaded.bank == null) {
    return CsvImportResult(0, [if (loaded.issues.isNotEmpty) BankEditor.fixMessage(loaded.issues.first) else 'Fix bank.yaml first']);
  }
  var bank = loaded.bank!;
  final errors = <String>[];
  var added = 0;
  for (var r = 1; r < rows.length; r++) {
    final rowNumber = r + 1;
    final cells = [for (var i = 0; i < csvHeader.length; i++) i < rows[r].length ? '${rows[r][i]}'.trim() : ''];
    if (cells.every((c) => c.isEmpty)) continue;
    String cell(String name) => cells[csvHeader.indexOf(name)];
    String? optional(String name) => cell(name).isEmpty ? null : cell(name);

    final sectionText = cell('section');
    final section = bank.sectionById(sectionText) ??
        bank.flatSections.where((s) => s.title.toLowerCase() == sectionText.toLowerCase()).firstOrNull;
    if (section == null) {
      errors.add('Row $rowNumber: unknown section "$sectionText"');
      continue;
    }

    const letters = ['a', 'b', 'c', 'd', 'e', 'f'];
    final correct = cell('correct').toLowerCase();
    if (!letters.contains(correct)) {
      errors.add('Row $rowNumber: correct must be a letter a–f');
      continue;
    }
    if (cell(correct).isEmpty) {
      errors.add('Row $rowNumber: correct answer "$correct" is blank');
      continue;
    }
    final answers = [
      for (final l in letters)
        if (cell(l).isNotEmpty) Answer(text: cell(l), correct: l == correct),
    ];

    String? image;
    if (optional('image') case final path?) {
      try {
        image = await importImage(p.joinAll([editor.repoPath, ...folder.split('/')]), path);
      } on FormatException catch (e) {
        errors.add('Row $rowNumber: ${e.message}');
        continue;
      } on FileSystemException {
        errors.add('Row $rowNumber: image not found: $path');
        continue;
      }
    }

    final question = Question(
      id: '',
      sectionId: section.id,
      question: cell('question'),
      answers: answers,
      image: image,
      hint: optional('hint'),
      explanation: optional('explanation'),
      reference: optional('reference'),
      tags: [for (final t in cell('tags').split(';')) if (t.trim().isNotEmpty) t.trim()],
    );
    final problems = questionProblems(question);
    if (problems.isNotEmpty) {
      errors.add('Row $rowNumber: ${problems.first}');
      continue;
    }
    try {
      bank = (await editor.saveQuestion(folder, question)).bank!;
    } on BankFileBrokenException catch (e) {
      errors.add('Row $rowNumber: ${e.message}');
      continue;
    }
    added++;
  }
  return CsvImportResult(added, errors);
}

/// Reads a CSV file and imports it. Excel's default "CSV (Comma delimited)"
/// is Windows-1252 rather than UTF-8, so that is tried when UTF-8 fails.
Future<CsvImportResult> importCsvFile(BankEditor editor, String folder, String path) async {
  final List<int> bytes;
  try {
    bytes = await File(path).readAsBytes();
  } on FileSystemException catch (e) {
    return CsvImportResult(0, ['Could not read ${p.basename(path)}: ${e.osError?.message ?? e.message}']);
  }
  String text;
  try {
    text = utf8.decode(bytes);
  } on FormatException {
    text = latin1.decode(bytes);
  }
  if (text.startsWith(String.fromCharCode(0xFEFF))) text = text.substring(1); // byte-order mark
  return importCsv(editor, folder, text);
}
