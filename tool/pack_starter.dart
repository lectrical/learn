// Packs the banks from a banks repo into the starter copy built into the app.
//
//   dart run tool/pack_starter.dart <path-to-banks-repo>
//
// Writes assets/starter_banks.zip containing banks/** only. Refuses to pack
// banks that have problems, so the app never ships a broken starter copy.
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:bank_format/bank_format.dart';

Future<void> main(List<String> args) async {
  if (args.length != 1) {
    stderr.writeln('Usage: dart run tool/pack_starter.dart <path-to-banks-repo>');
    exitCode = 64;
    return;
  }
  final repo = DirectorySource(args.single);
  final results = await loadBanksRepo(repo);
  final problems = [for (final r in results) ...r.issues];
  if (results.isEmpty || problems.isNotEmpty) {
    stderr.writeln(results.isEmpty ? 'No banks found.' : problems.join('\n'));
    exitCode = 1;
    return;
  }

  final archive = Archive();
  for (final path in await repo.listFiles('banks')) {
    final bytes = await repo.readBytes(path);
    archive.addFile(ArchiveFile(path, bytes!.length, bytes));
  }
  final out = File('assets/starter_banks.zip');
  await out.parent.create(recursive: true);
  await out.writeAsBytes(ZipEncoder().encode(archive));
  final questions = results.fold<int>(0, (n, r) => n + r.bank!.allQuestions.length);
  stdout.writeln('Packed ${results.length} bank(s), $questions question(s) into ${out.path}');
}
