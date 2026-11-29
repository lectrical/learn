import 'dart:io';
import 'dart:math';

import 'package:path/path.dart' as p;

import 'ids.dart';
import 'models.dart';
import 'parser.dart';
import 'source.dart';
import 'writer.dart';

/// Gives every question without an id a new one, in the banks repo at
/// [repoPath]. Only section files that had missing ids are rewritten.
/// Returns how many ids were added.
Future<int> fixIds(String repoPath, {Random? random}) async {
  final repo = DirectorySource(repoPath);
  final results = await loadBanksRepo(repo);
  final taken = <String>{
    for (final r in results)
      if (r.bank != null) ...r.bank!.allQuestions.map((q) => q.id).where((id) => id.isNotEmpty),
  };
  var added = 0;
  for (final r in results) {
    final bank = r.bank;
    if (bank == null) continue;
    for (final section in bank.flatSections) {
      final file = section.file;
      final questions = bank.questionsBySection[section.id] ?? const <Question>[];
      if (file == null || !questions.any((q) => q.id.isEmpty)) continue;
      final fixed = [
        for (final q in questions)
          if (q.id.isEmpty) q.copyWith(id: _freshId(taken, random)) else q,
      ];
      added += questions.where((q) => q.id.isEmpty).length;
      final path = p.joinAll([repoPath, ...bank.folder.split('/'), ...file.split('/')]);
      await File(path).writeAsString(writeSectionYaml(section.id, fixed));
    }
  }
  return added;
}

String _freshId(Set<String> taken, Random? random) {
  while (true) {
    final id = newQuestionId(random);
    if (taken.add(id)) return id;
  }
}
