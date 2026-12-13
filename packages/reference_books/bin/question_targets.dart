// Lists everything in the checked book that should have a question, with its section and topic,
// and splits the list into batches for the drafting helpers.
//
//   dart run reference_books:question_targets <folder> "<name>" [--topics tool/topics.yaml]
//
// Reads <folder>/<name>.regs (from index_book), the checked pages in <folder>/<name>.checked
// (for appendix tables) and the topic keys. Writes <folder>/<name>.targets.json and
// <folder>/<name>.batches.txt (one batch per line, ids separated by " | "). Both hold text or
// titles from the book, so they stay in reference-materials and are never committed.
// Exits with 64 when used wrongly and 1 when there is nothing to read or a target has no topic.
import 'dart:io';

import 'package:args/args.dart';
import 'package:path/path.dart' as p;
import 'package:reference_books/reference_books.dart';

const usage = 'Usage: question_targets <folder> "<name>" [--topics tool/topics.yaml]';

void main(List<String> arguments) {
  final parser = ArgParser()
    ..addOption('topics', defaultsTo: p.join('tool', 'topics.yaml'), help: 'Which regulations go under each topic.');
  final ArgResults args;
  try {
    args = parser.parse(arguments);
  } on FormatException catch (e) {
    stderr.writeln('${e.message}\n$usage');
    exitCode = 64;
    return;
  }
  if (args.rest.length != 2) {
    stderr.writeln('$usage\n${parser.usage}');
    exitCode = 64;
    return;
  }
  final [folder, name] = args.rest;

  final regsDir = Directory(p.join(folder, '$name.regs'));
  if (!regsDir.existsSync()) {
    stderr.writeln('No regulations in ${regsDir.path}: run index_book first');
    exitCode = 1;
    return;
  }
  final topicsFile = File(args.option('topics')!);
  if (!topicsFile.existsSync()) {
    stderr.writeln('No topics file at ${topicsFile.path}');
    exitCode = 1;
    return;
  }

  final files = {for (final f in regsDir.listSync().whereType<File>()) p.basename(f.path): f.readAsStringSync()};
  final pages = readCopy(p.join(folder, '$name.checked'), extension: '.md');
  final keys = readTopicKeys(topicsFile.readAsStringSync());

  final targets = <Target>[];
  final missing = <String>[];
  for (final t in findTargets(files, pages: pages)) {
    final topic = topicFor(t, keys);
    if (topic == null) {
      missing.add(t.id);
    } else {
      targets.add(t.withTopic(topic));
    }
  }
  if (missing.isNotEmpty) {
    for (final id in missing) {
      stderr.writeln('No topic for $id: add a key for it to ${topicsFile.path}');
    }
    exitCode = 1;
    return;
  }

  File(p.join(folder, '$name.targets.json')).writeAsStringSync(targetsToJson(targets));
  final batches = batchTargets(targets);
  File(
    p.join(folder, '$name.batches.txt'),
  ).writeAsStringSync(batches.map((b) => '${b.map((t) => t.id).join(' | ')}\n').join());

  int count(TargetKind kind) => targets.where((t) => t.kind == kind).length;
  stdout.writeln(
    '${targets.length} target(s): ${count(TargetKind.regulation)} regulation(s), '
    '${count(TargetKind.definition)} definition(s), ${count(TargetKind.table)} table(s)',
  );
  final bySection = <String, int>{};
  for (final t in targets) {
    bySection[t.section] = (bySection[t.section] ?? 0) + 1;
  }
  for (final section in bySection.keys.toList()..sort()) {
    stdout.writeln('  $section: ${bySection[section]}');
  }
  stdout.writeln('${batches.length} batch(es) in ${p.join(folder, '$name.batches.txt')}');
}
