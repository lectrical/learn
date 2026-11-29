// Checks every bank in a Lectrical Learn banks repo.
//
//   dart run bank_format:validate <path-to-banks-repo> [--fix-ids]
//
// Prints one line per problem as `file:line — message`, then a summary.
// Exits with 0 when there are no problems and 1 otherwise.
import 'dart:io';

import 'package:args/args.dart';
import 'package:bank_format/bank_format.dart';

Future<void> main(List<String> arguments) async {
  final parser = ArgParser()
    ..addFlag('fix-ids', negatable: false, help: 'Give questions without an id a new one before checking.')
    ..addFlag('help', abbr: 'h', negatable: false);
  final ArgResults args;
  try {
    args = parser.parse(arguments);
  } on FormatException catch (e) {
    stderr.writeln(e.message);
    stderr.writeln('Usage: validate <path-to-banks-repo> [--fix-ids]');
    exitCode = 64;
    return;
  }
  if (args['help'] == true) {
    stdout.writeln('Usage: validate <path-to-banks-repo> [--fix-ids]\n${parser.usage}');
    return;
  }
  final repoPath = args.rest.isEmpty ? '.' : args.rest.first;
  if (!Directory(repoPath).existsSync()) {
    stderr.writeln('Folder not found: $repoPath');
    exitCode = 1;
    return;
  }

  if (args['fix-ids'] == true) {
    final added = await fixIds(repoPath);
    stdout.writeln('Added $added id(s)');
  }

  final results = await loadBanksRepo(DirectorySource(repoPath));
  if (results.isEmpty) {
    stdout.writeln('No banks found under $repoPath/banks');
    exitCode = 1;
    return;
  }
  var questions = 0;
  var problems = 0;
  for (final r in results) {
    questions += r.bank?.allQuestions.length ?? 0;
    for (final issue in r.issues) {
      stdout.writeln(issue);
      problems++;
    }
  }
  stdout.writeln('${results.length} bank(s), $questions question(s), $problems problem(s)');
  exitCode = problems == 0 ? 0 : 1;
}
