// Shows which question targets a bank already covers, and writes the rest as the next batches.
//
//   dart run reference_books:coverage <folder> "<name>" <bank folder>
//
// Reads <folder>/<name>.targets.json (from question_targets), <folder>/<name>.skipped.json if
// there is one (target id → why it was skipped) and the bank. Prints covered, missing and skipped
// counts by section and chapter, lists the skips, and writes the missing targets to
// <folder>/<name>.batches.txt, so a stopped run starts again from them.
// Exits with 64 when used wrongly and 1 when the targets or the bank can't be read.
import 'dart:convert';
import 'dart:io';

import 'package:bank_format/bank_format.dart';
import 'package:path/path.dart' as p;
import 'package:reference_books/reference_books.dart';

const usage = 'Usage: coverage <folder> "<name>" <bank folder>';

Future<void> main(List<String> arguments) async {
  if (arguments.length != 3) {
    stderr.writeln(usage);
    exitCode = 64;
    return;
  }
  final [folder, name, bankPath] = arguments;

  final targetsFile = File(p.join(folder, '$name.targets.json'));
  if (!targetsFile.existsSync()) {
    stderr.writeln('No ${targetsFile.path}: run question_targets first');
    exitCode = 1;
    return;
  }
  final targets = targetsFromJson(targetsFile.readAsStringSync());
  final skippedFile = File(p.join(folder, '$name.skipped.json'));
  final skipped = skippedFile.existsSync()
      ? (jsonDecode(skippedFile.readAsStringSync()) as Map<String, dynamic>).cast<String, String>()
      : <String, String>{};

  final loaded = await loadBank(DirectorySource(p.dirname(bankPath)), p.basename(bankPath));
  final bank = loaded.bank;
  if (bank == null) {
    stderr.writeln('Could not read the bank at $bankPath');
    for (final issue in loaded.issues) {
      stderr.writeln('  ${issue.file}: ${issue.message}');
    }
    exitCode = 1;
    return;
  }

  final c = coverageOf(targets, bank.allQuestions, skipped);
  final counts = <String, List<int>>{}; // section, then "section / group" → covered, missing, skipped
  void count(Target t, int which) {
    for (final key in [t.section, '${t.section} / ${t.group}']) {
      (counts[key] ??= [0, 0, 0])[which]++;
    }
  }

  for (final t in targets) {
    count(t, c.covered.containsKey(t) ? 0 : (c.skipped.containsKey(t) ? 2 : 1));
  }
  for (final key in counts.keys.toList()..sort()) {
    final [covered, missing, skips] = counts[key]!;
    final indent = key.contains(' / ') ? '    ' : '';
    stdout.writeln('$indent$key: $covered covered, $missing missing, $skips skipped');
  }
  if (c.skipped.isNotEmpty) {
    stdout.writeln('\nSkipped, for the owner to check:');
    c.skipped.forEach((t, reason) => stdout.writeln('  ${t.id}: $reason'));
  }

  final batches = batchTargets(c.missing);
  final batchesFile = File(p.join(folder, '$name.batches.txt'));
  batchesFile.writeAsStringSync(batches.map((b) => '${b.map((t) => t.id).join(' | ')}\n').join());
  stdout.writeln(
    '\n${c.covered.length} covered, ${c.missing.length} missing, ${c.skipped.length} skipped; '
    '${batches.length} batch(es) in ${batchesFile.path}',
  );
}
