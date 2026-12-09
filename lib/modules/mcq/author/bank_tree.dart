import 'package:bank_format/bank_format.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/dialogs.dart';
import '../learn/mcq_providers.dart';
import 'author_controller.dart';
import 'bank_editor.dart';
import 'csv_import.dart';

/// Left pane: banks and their sections. Drag a section onto another to move
/// it inside, or onto a bank to move it to the top level.
class BankTree extends ConsumerWidget {
  const BankTree({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(authorControllerProvider);
    final c = ref.read(authorControllerProvider.notifier);
    final colours = context.colours;
    final type = context.theme.typography.body;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 4),
            children: [
              for (final r in state.banks) ...[
                DragTarget<String>(
                  onAcceptWithDetails: (d) => _move(context, ref, r.folder, d.data, null),
                  builder: (context, candidates, _) => _Row(
                    selected: state.folder == r.folder,
                    highlighted: candidates.isNotEmpty,
                    indent: 8,
                    onPress: () => c.selectBank(r.folder),
                    leading: ColourDot(colour: bankColour(r.bank?.meta.colour ?? '#999999')),
                    title: Text(r.bank?.meta.title ?? r.folder, style: type.sm.copyWith(fontWeight: FontWeight.w700, color: colours.text)),
                    trailing: [
                      if (r.issues.isNotEmpty)
                        FTooltip(
                          tipBuilder: (context, _) => Text('${r.issues.length} problem(s)'),
                          child: Icon(FLucideIcons.circleAlert, size: 14, color: colours.wrong),
                        ),
                      ActionsMenu(
                        label: 'Bank actions',
                        actions: [
                          ('Add section', () => _bankAction(context, ref, r, 'section')),
                          ('Mock test papers', () => _bankAction(context, ref, r, 'tests')),
                          ('Bank settings', () => _bankAction(context, ref, r, 'settings')),
                          ('Question coverage', () => _bankAction(context, ref, r, 'coverage')),
                          ('Mark all drafts checked', () => _bankAction(context, ref, r, 'checkAll')),
                          ('Import CSV', () => _bankAction(context, ref, r, 'csv')),
                        ],
                      ),
                    ],
                  ),
                ),
                if (r.bank != null)
                  for (final (s, depth) in sectionsWithDepth(r.bank!))
                    _SectionRow(result: r, section: s, depth: depth, selected: state.folder == r.folder && state.sectionId == s.id),
              ],
            ],
          ),
        ),
        Container(height: 1, color: colours.border),
        Padding(
          padding: const EdgeInsets.all(8),
          child: FButton(
            variant: .outline,
            onPress: () => _newBank(context, ref),
            prefix: const Icon(FLucideIcons.plus),
            child: const Text('New bank'),
          ),
        ),
      ],
    );
  }

  static Future<void> _move(BuildContext context, WidgetRef ref, String folder, String sectionId, String? parentId) async {
    final c = ref.read(authorControllerProvider.notifier);
    if (sectionId == parentId) return;
    try {
      await c.apply((e) => e.moveSection(folder, sectionId, newParentId: parentId, index: 1 << 20));
    } on ArgumentError {
      if (context.mounted) showToast(context, "A section can't go inside itself");
    }
  }

  static Future<void> _newBank(BuildContext context, WidgetRef ref) async {
    final title = await askText(context, title: 'New bank', label: 'Bank title');
    if (title == null) return;
    final c = ref.read(authorControllerProvider.notifier);
    await c.apply((e) => e.createBank(title));
    c.selectBank(ref.read(authorControllerProvider).banks.last.folder);
  }

  static Future<void> _bankAction(BuildContext context, WidgetRef ref, LoadResult r, String action) async {
    final c = ref.read(authorControllerProvider.notifier);
    final name = r.folder.split('/').last;
    switch (action) {
      case 'section':
        final title = await askText(context, title: 'Add section', label: 'Section title');
        if (title != null) await c.apply((e) => e.addSection(r.folder, title));
      case 'tests':
        context.push('/mcq/author/tests/$name');
      case 'settings':
        context.push('/mcq/author/bank/$name');
      case 'coverage':
        context.push('/mcq/author/coverage/$name');
      case 'checkAll':
        final drafts = r.bank?.allQuestions.where((q) => q.labels.contains(draftLabel)).length ?? 0;
        if (drafts == 0) {
          showToast(context, 'No unchecked drafts in this bank');
          return;
        }
        final ok = await confirmDialog(
          context,
          title: 'Mark $drafts ${drafts == 1 ? 'draft' : 'drafts'} as checked?',
          body: 'Only the "$draftLabel" label comes off. Other labels stay. Nothing is published until you push.',
          confirm: 'Mark checked',
        );
        if (ok) await c.apply((e) => e.removeLabel(r.folder, draftLabel));
      case 'csv':
        final file = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['csv']);
        if (file?.path == null) return;
        final result = await importCsvFile(BankEditor(c.repoPath), r.folder, file!.path!);
        await c.reload();
        if (!context.mounted) return;
        await showFDialog<void>(
          context: context,
          builder: (context, style, animation) => AppDialog(
            animation: animation,
            title: 'Added ${result.added} question(s)',
            content: result.errors.isEmpty
                ? null
                : ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 360),
                    child: SingleChildScrollView(child: Text(result.errors.join('\n'))),
                  ),
            onConfirm: () => Navigator.pop(context),
            actions: [FButton(mainAxisSize: MainAxisSize.min, onPress: () => Navigator.pop(context), child: const Text('OK'))],
          ),
        );
    }
  }
}

/// One row of the tree: a bank or a section.
class _Row extends StatelessWidget {
  const _Row({
    required this.selected,
    required this.indent,
    required this.onPress,
    required this.leading,
    required this.title,
    this.trailing = const [],
    this.highlighted = false,
  });

  final bool selected;
  final bool highlighted;
  final double indent;
  final VoidCallback onPress;
  final Widget leading;
  final Widget title;
  final List<Widget> trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    return FTappable(
      selected: selected,
      onPress: onPress,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        padding: EdgeInsets.only(left: indent, right: 2),
        constraints: const BoxConstraints(minHeight: 36),
        decoration: BoxDecoration(
          color: highlighted ? c.tint(c.primary) : (selected ? c.picked(c.deepShade) : null),
          borderRadius: corners,
        ),
        child: Row(children: [
          leading,
          const SizedBox(width: 10),
          Expanded(child: title),
          ...trailing,
        ]),
      ),
    );
  }
}

class _SectionRow extends ConsumerWidget {
  const _SectionRow({required this.result, required this.section, required this.depth, required this.selected});

  final LoadResult result;
  final SectionDef section;
  final int depth;
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(authorControllerProvider.notifier);
    final colours = context.colours;
    final type = context.theme.typography.body;
    final bank = result.bank!;
    final count = bank.sectionAndDescendants(section.id).fold<int>(0, (n, id) => n + (bank.questionsBySection[id]?.length ?? 0));
    return DragTarget<String>(
      onAcceptWithDetails: (d) => BankTree._move(context, ref, result.folder, d.data, section.id),
      builder: (context, candidates, _) => Draggable<String>(
        data: section.id,
        feedback: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: colours.card,
            border: Border.all(color: colours.border),
            borderRadius: corners,
          ),
          child: Text(section.title, style: type.sm.copyWith(color: colours.text, decoration: TextDecoration.none)),
        ),
        child: _Row(
          selected: selected,
          highlighted: candidates.isNotEmpty,
          indent: 24.0 + depth * 18,
          onPress: () => c.selectSection(result.folder, section.id),
          leading: Icon(section.children.isEmpty ? FLucideIcons.fileText : FLucideIcons.folder, size: 16, color: colours.mutedText),
          title: Text(section.title, style: type.sm.copyWith(color: colours.text)),
          trailing: [
            Text('$count', style: type.xs.copyWith(color: colours.mutedText)),
            ActionsMenu(
              key: Key('section-menu-${section.id}'),
              label: 'Section actions',
              actions: [
                ('Add subsection', () => _action(context, ref, 'sub')),
                ('Rename', () => _action(context, ref, 'rename')),
                ('Delete', () => _action(context, ref, 'delete')),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _action(BuildContext context, WidgetRef ref, String action) async {
    final c = ref.read(authorControllerProvider.notifier);
    switch (action) {
      case 'sub':
        final title = await askText(context, title: 'Add subsection to ${section.title}', label: 'Section title');
        if (title != null) await c.apply((e) => e.addSection(result.folder, title, parentId: section.id));
      case 'rename':
        final title = await askText(context, title: 'Rename section', label: 'Section title', initial: section.title);
        if (title != null) await c.apply((e) => e.renameSection(result.folder, section.id, title));
      case 'delete':
        try {
          await c.apply((e) => e.deleteSection(result.folder, section.id));
        } on SectionNotEmptyException {
          if (context.mounted) await _offerMove(context, ref);
        }
    }
  }

  /// A section with questions can't be deleted; offer to move them first.
  Future<void> _offerMove(BuildContext context, WidgetRef ref) async {
    final bank = result.bank!;
    final move = await confirmDialog(
      context,
      title: 'This section still has questions',
      body: 'Move its questions (and those in its subsections) somewhere else first, then delete it.',
      confirm: 'Move them to…',
    );
    if (!move || !context.mounted) return;
    final inside = bank.sectionAndDescendants(section.id);
    final target = await pickSection(context, bank, exclude: inside);
    if (target == null) return;
    final ids = {for (final q in bank.allQuestions) if (inside.contains(q.sectionId)) q.id};
    final c = ref.read(authorControllerProvider.notifier);
    await c.apply((e) => e.moveQuestions(result.folder, ids, target));
    await c.apply((e) => e.deleteSection(result.folder, section.id));
  }
}

/// Asks for one line of text. Returns null when cancelled or left empty.
Future<String?> askText(BuildContext context, {required String title, required String label, String initial = ''}) async {
  final text = await textDialog(context, title: title, hint: label, initial: initial, confirm: 'OK');
  return text == null || text.isEmpty ? null : text;
}

/// Picks a section of [bank], leaving out [exclude].
Future<String?> pickSection(BuildContext context, Bank bank, {Set<String> exclude = const {}}) => showFDialog<String>(
      context: context,
      builder: (context, style, animation) => AppDialog(
        animation: animation,
        title: 'Choose a section',
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 420),
          child: SingleChildScrollView(
            child: FItemGroup(children: [
              for (final (s, depth) in sectionsWithDepth(bank))
                if (!exclude.contains(s.id))
                  FItem(
                    title: Padding(padding: EdgeInsets.only(left: depth * 18.0), child: Text(s.title)),
                    onPress: () => Navigator.pop(context, s.id),
                  ),
            ]),
          ),
        ),
        actions: [
          FButton(variant: .outline, mainAxisSize: MainAxisSize.min, onPress: () => Navigator.pop(context), child: const Text('Cancel')),
        ],
      ),
    );
