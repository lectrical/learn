import 'dart:convert';
import 'dart:io';

import 'package:bank_format/bank_format.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reference_books/reference_books.dart';

import '../../../core/app_theme.dart';
import '../../../core/palette.dart';
import '../../../core/widgets/area_box.dart';
import '../../../core/layout.dart';
import '../../../core/settings.dart';
import '../../../core/widgets/app_page.dart';
import 'author_controller.dart';
import 'regs_source.dart';

/// Which regulations, definitions and tables of the checked book have a question in this bank:
/// by section, then chapter. Opening a missing one starts a question about it; opening a covered
/// one opens its first question.
class CoverageScreen extends ConsumerStatefulWidget {
  const CoverageScreen({super.key, required this.folderName});

  final String folderName;

  @override
  ConsumerState<CoverageScreen> createState() => _CoverageScreenState();
}

class _CoverageScreenState extends ConsumerState<CoverageScreen> {
  final _open = <String>{};

  @override
  Widget build(BuildContext context) {
    final folder = 'banks/${widget.folderName}';
    final bank = ref.watch(authorControllerProvider).banks.where((b) => b.folder == folder).firstOrNull?.bank;
    final targets = ref.watch(regsTargetsProvider);
    final c = context.colours;
    final muted = context.theme.typography.body.sm.copyWith(color: c.mutedText);
    final title = 'Question coverage${bank == null ? '' : ' — ${bank.meta.title}'}';
    if (bank == null || targets is AsyncLoading) return LoadingPage(title: title);
    final all = targets.value;
    if (all == null) {
      return AppPage(
        title: title,
        body: Padding(
          padding: pagePadding(context, maxWidth: formWidth),
          child: Text('Choose the checked regulations folder in Settings → Publishing first.', style: muted),
        ),
      );
    }
    final coverage = coverageOf(all, bank.allQuestions, _skipped(ref.read(settingsProvider).regsPath));
    return AppPage(
      title: title,
      body: ListView(
        padding: pagePadding(context, maxWidth: formWidth),
        children: [
          for (final (i, section) in _inOrder(all.map((t) => t.section)).indexed)
            AreaBox(
              area: Area.values[i % Area.values.length],
              title: bank.sectionById(section)?.title ?? section,
              children: [
                Text(_counts(all.where((t) => t.section == section), coverage), style: muted),
                for (final group in _inOrder(all.where((t) => t.section == section).map((t) => t.group)))
                  ..._group(context, bank, folder, all.where((t) => t.section == section && t.group == group), coverage),
              ],
            ),
        ],
      ),
    );
  }

  List<Widget> _group(BuildContext context, Bank bank, String folder, Iterable<Target> targets, Coverage coverage) {
    final c = context.colours;
    final type = context.theme.typography.body;
    final group = targets.first.group;
    final key = '${targets.first.section}/$group';
    final open = _open.contains(key);
    return [
      FTappable(
        semanticsLabel: '${_groupName(group)}, ${_counts(targets, coverage)}',
        onPress: () => setState(() => open ? _open.remove(key) : _open.add(key)),
        child: TapRow(
          child: Row(
            children: [
              Icon(open ? FLucideIcons.chevronDown : FLucideIcons.chevronRight, size: 16, color: c.mutedText),
              const SizedBox(width: 8),
              Expanded(
                child: Text(_groupName(group), style: type.md.copyWith(color: c.text)),
              ),
              Text(_counts(targets, coverage), style: type.sm.copyWith(color: c.mutedText)),
            ],
          ),
        ),
      ),
      if (_findCount(bank, group) case (final n, final m) when m > 0)
        Padding(
          padding: const EdgeInsets.only(left: 24, bottom: 4),
          child: Text('$n of $m with How to find it', style: type.sm.copyWith(color: c.mutedText)),
        ),
      if (open)
        for (final t in targets)
          FTappable(
            onPress: coverage.skipped.containsKey(t) ? null : () => _openTarget(context, bank, folder, t, coverage),
            child: TapRow(
              child: Padding(
                padding: const EdgeInsets.only(left: 24),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        t.kind == TargetKind.definition || t.title.isEmpty ? t.id : '${t.id} ${t.title}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: type.sm.copyWith(color: c.text),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(_state(t, coverage), style: type.sm.copyWith(color: c.mutedText)),
                  ],
                ),
              ),
            ),
          ),
    ];
  }

  Future<void> _openTarget(BuildContext context, Bank bank, String folder, Target t, Coverage coverage) async {
    final controller = ref.read(authorControllerProvider.notifier);
    final questions = coverage.covered[t];
    await controller.selectBank(folder);
    if (questions != null) {
      await controller.selectQuestion(questions.first);
    } else {
      final section = bank.sectionById(t.section) ?? bank.flatSections.firstOrNull;
      if (section == null) return;
      await controller.selectSection(folder, section.id);
      await controller.newQuestion(reference: referenceFor(t));
    }
    if (context.mounted) context.pop();
  }

  static String _state(Target t, Coverage coverage) {
    final questions = coverage.covered[t]?.length;
    if (questions != null) return questions == 1 ? '1 question' : '$questions questions';
    final reason = coverage.skipped[t];
    return reason != null ? 'Skipped: $reason' : 'No question yet';
  }

  static String _counts(Iterable<Target> targets, Coverage coverage) {
    final covered = targets.where(coverage.covered.containsKey).length;
    final skipped = targets.where(coverage.skipped.containsKey).length;
    return '$covered covered, ${targets.length - covered - skipped} missing, $skipped skipped';
  }

  /// How many of the questions in chapter [group] have a How to find it note, of how many.
  static (int, int) _findCount(Bank bank, String group) {
    final here = [
      for (final q in bank.allQuestions)
        if (placeOfQuestion(q)?.chapter == group) q,
    ];
    return (here.where((q) => q.find != null && !q.find!.isEmpty).length, here.length);
  }

  static String _groupName(String group) => switch (group) {
    'definitions' => 'Definitions',
    final g when g.startsWith('Appendix') => g,
    final g when g.length == 3 => 'Section $g',
    final g => 'Chapter $g',
  };

  static List<String> _inOrder(Iterable<String> keys) => {for (final k in keys) k}.toList();

  /// Target id → why it was skipped, from `<book>.skipped.json` beside the `.regs` folder.
  static Map<String, String> _skipped(String regsPath) {
    if (!regsPath.endsWith('.regs')) return const {};
    final file = File('${regsPath.substring(0, regsPath.length - '.regs'.length)}.skipped.json');
    if (!file.existsSync()) return const {};
    try {
      return (jsonDecode(file.readAsStringSync()) as Map<String, dynamic>).cast<String, String>();
    } on FormatException {
      return const {};
    }
  }
}
