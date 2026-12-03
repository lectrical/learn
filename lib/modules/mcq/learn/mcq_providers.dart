import 'package:bank_format/bank_format.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../data/answer_log.dart';
import '../data/bank_store.dart';
import '../data/session_repository.dart';
import '../data/stats_repository.dart';
import '../tags/tag.dart';
import '../tags/topic_label.dart';

/// The folder that bank folders (and so their images) live in.
final imageRootProvider = FutureProvider<String>((ref) => ref.watch(bankStoreProvider).sourceRoot());

final bankByIdProvider = FutureProvider.family<Bank?, String>((ref, bankId) async {
  final banks = await ref.watch(banksProvider.future);
  for (final b in banks) {
    if (b.meta.id == bankId) return b;
  }
  return null;
});

/// What the Practise screen shows for a bank.
class PracticeData {
  PracticeData(this.bank, this.log, this.tags);

  final Bank bank;
  final AnswerLog log;

  /// Every topic, skill, difficulty and stats tag, in display order.
  final List<Tag> tags;

  /// How well the learner is doing on each topic (big and small) and skill.
  late final Map<Tag, TopicLabel> labels = {
    for (final t in tags)
      if (t.group == TagGroup.topics || t.group == TagGroup.skills)
        for (final row in [t, ...t.children]) row: scoreOf(row.questionIds, log).label,
  };
}

/// Null if the bank is missing.
final practiceDataProvider = FutureProvider.autoDispose.family<PracticeData?, String>((ref, bankId) async {
  final sessions = ref.watch(sessionRepositoryProvider);
  final bank = await ref.watch(bankByIdProvider(bankId).future);
  if (bank == null) return null;
  final log = await ref.watch(answerLogProvider(bankId).future);
  return PracticeData(bank, log, allTags(bank, log, await sessions.bookmarks(bankId)));
});

/// Every answer given to a bank's questions. Empty if the bank is missing.
final answerLogProvider = FutureProvider.autoDispose.family<AnswerLog, String>((ref, bankId) async {
  final bank = await ref.watch(bankByIdProvider(bankId).future);
  return bank == null ? AnswerLog(const []) : ref.watch(answerLogRepositoryProvider).forBank(bank);
});

final openSessionProvider = FutureProvider.autoDispose.family<SessionView?, SessionMode>(
  (ref, mode) => ref.watch(sessionRepositoryProvider).findOpen(mode),
);

final bankStatsProvider = FutureProvider.autoDispose.family<BankStats?, String>((ref, bankId) async {
  final bank = await ref.watch(bankByIdProvider(bankId).future);
  return bank == null ? null : ref.watch(statsRepositoryProvider).forBank(bank);
});

/// A bank's accent colour from its `#RRGGBB` value.
Color bankColour(String hex) {
  final v = int.tryParse(hex.replaceFirst('#', ''), radix: 16);
  return v == null ? const Color(0xFFF5A623) : Color(0xFF000000 | v);
}

/// Text that reads well on [background].
Color onColour(Color background) =>
    ThemeData.estimateBrightnessForColor(background) == Brightness.dark ? Colors.white : Colors.black;

/// The absolute folder of the bank with [bankId], for resolving image paths.
String bankFolderPath(String imageRoot, Bank? bank, String bankId) =>
    p.joinAll([imageRoot, ...(bank?.folder ?? 'banks/$bankId').split('/')]);

/// Each section with its depth in the tree, in display order.
List<(SectionDef, int)> sectionsWithDepth(Bank bank) {
  final out = <(SectionDef, int)>[];
  void walk(List<SectionDef> list, int depth) {
    for (final s in list) {
      out.add((s, depth));
      walk(s.children, depth + 1);
    }
  }

  walk(bank.sections, 0);
  return out;
}

/// Every section as a unique picker label → section id, in tree order.
/// A title used more than once says which section it's in, e.g.
/// "General (in Part 4)", so no section is hidden behind another with the
/// same name. With [indent], nested sections are indented.
Map<String, String> sectionChoices(Bank bank, {bool indent = false}) {
  final parentTitle = <String, String>{};
  void walk(List<SectionDef> list, String? parent) {
    for (final s in list) {
      if (parent != null) parentTitle[s.id] = parent;
      walk(s.children, s.title);
    }
  }

  walk(bank.sections, null);
  final uses = <String, int>{};
  for (final s in bank.flatSections) {
    uses[s.title] = (uses[s.title] ?? 0) + 1;
  }
  final out = <String, String>{};
  for (final (s, depth) in sectionsWithDepth(bank)) {
    var label = s.title;
    if (uses[s.title]! > 1 && parentTitle[s.id] != null) label = '$label (in ${parentTitle[s.id]})';
    if (out.containsKey('${indent ? '   ' * depth : ''}$label')) label = '$label [${s.id}]';
    out['${indent ? '   ' * depth : ''}$label'] = s.id;
  }
  return out;
}

String formatDuration(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
  final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return h > 0 ? '$h:$m:$s' : '$m:$s';
}
