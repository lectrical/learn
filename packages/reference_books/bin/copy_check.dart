// Checks that a bank's questions are in our own words: no run of 8 or more words may match the
// checked text of the regulation, definition or table a question's reference names.
//
//   dart run reference_books:copy_check <folder> "<name>" <bank folder>
//
// Reads <folder>/<name>.targets.json (from question_targets) and the bank. Checks each question's
// text, answers, hint, explanation and find note's reasons, and prints `q-xxxxxxxx: "<copied words>"`
// for each run.
// Exits with 1 when anything is copied, 64 when used wrongly.
import 'dart:io';

import 'package:bank_format/bank_format.dart';
import 'package:path/path.dart' as p;
import 'package:reference_books/reference_books.dart';

const usage = 'Usage: copy_check <folder> "<name>" <bank folder>';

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
  final loaded = await loadBank(DirectorySource(p.dirname(bankPath)), p.basename(bankPath));
  final bank = loaded.bank;
  if (bank == null) {
    stderr.writeln('Could not read the bank at $bankPath');
    exitCode = 1;
    return;
  }

  var checked = 0;
  var copied = 0;
  for (final q in bank.allQuestions) {
    if (q.reference == null) continue;
    final covered = readReference(q.reference!);
    final theirs = [
      for (final t in targets)
        if (covers(covered, t)) [t.title, ...t.text].join(' '),
    ];
    if (theirs.isEmpty) continue;
    checked++;
    final ours = [
      q.question,
      for (final a in q.answers) a.text,
      ?q.hint,
      ?q.explanation,
      ?q.find?.why,
      ?q.find?.notHereWhy,
    ];
    final name = q.id.isEmpty ? 'new question "${q.question}"' : q.id;
    for (final run in {for (final text in ours) ...sharedRuns(text, theirs)}) {
      stdout.writeln('$name: "$run"');
      copied++;
    }
  }
  if (copied > 0) {
    stdout.writeln('$copied copied run(s): reword them in our own words');
    exitCode = 1;
  } else {
    stdout.writeln('No copied runs in $checked question(s)');
  }
}
