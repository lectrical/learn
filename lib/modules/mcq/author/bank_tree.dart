import 'package:bank_format/bank_format.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'dart:io';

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
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Expanded(
          child: ListView(
            children: [
              for (final r in state.banks) ...[
                DragTarget<String>(
                  onAcceptWithDetails: (d) => _move(context, ref, r.folder, d.data, null),
                  builder: (context, _, _) => ListTile(
                    selected: state.folder == r.folder,
                    leading: CircleAvatar(radius: 8, backgroundColor: bankColour(r.bank?.meta.colour ?? '#999999')),
                    title: Text(r.bank?.meta.title ?? r.folder, style: const TextStyle(fontWeight: FontWeight.bold)),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      if (r.issues.isNotEmpty)
                        Tooltip(
                          message: '${r.issues.length} problem(s)',
                          child: Icon(Icons.circle, size: 10, color: scheme.error),
                        ),
                      PopupMenuButton<String>(
                        tooltip: 'Bank actions',
                        onSelected: (v) => _bankAction(context, ref, r, v),
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'section', child: Text('Add section')),
                          PopupMenuItem(value: 'tests', child: Text('Mock test papers')),
                          PopupMenuItem(value: 'settings', child: Text('Bank settings')),
                          PopupMenuItem(value: 'csv', child: Text('Import CSV')),
                        ],
                      ),
                    ]),
                    onTap: () => c.selectBank(r.folder),
                  ),
                ),
                if (r.bank != null)
                  for (final (s, depth) in sectionsWithDepth(r.bank!))
                    _SectionRow(result: r, section: s, depth: depth, selected: state.folder == r.folder && state.sectionId == s.id),
              ],
            ],
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _newBank(context, ref),
                icon: const Icon(Icons.add),
                label: const Text('New bank'),
              ),
            ),
          ]),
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
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("A section can't go inside itself")));
      }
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
      case 'csv':
        final file = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['csv']);
        if (file?.path == null) return;
        final result = await importCsv(BankEditor(c.repoPath), r.folder, await File(file!.path!).readAsString());
        await c.reload();
        if (!context.mounted) return;
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('Added ${result.added} question(s)'),
            content: result.errors.isEmpty
                ? null
                : SizedBox(width: 480, child: SingleChildScrollView(child: Text(result.errors.join('\n')))),
            actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))],
          ),
        );
    }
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
    final bank = result.bank!;
    final count = bank.sectionAndDescendants(section.id).fold<int>(0, (n, id) => n + (bank.questionsBySection[id]?.length ?? 0));
    final tile = ListTile(
      dense: true,
      selected: selected,
      contentPadding: EdgeInsets.only(left: 24.0 + depth * 18, right: 4),
      leading: Icon(section.children.isEmpty ? Icons.article_outlined : Icons.folder_outlined, size: 20),
      title: Text(section.title),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        Text('$count'),
        PopupMenuButton<String>(
          key: Key('section-menu-${section.id}'),
          tooltip: 'Section actions',
          onSelected: (v) => _action(context, ref, v),
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'sub', child: Text('Add subsection')),
            PopupMenuItem(value: 'rename', child: Text('Rename')),
            PopupMenuItem(value: 'delete', child: Text('Delete')),
          ],
        ),
      ]),
      onTap: () => c.selectSection(result.folder, section.id),
    );
    return DragTarget<String>(
      onAcceptWithDetails: (d) => BankTree._move(context, ref, result.folder, d.data, section.id),
      builder: (context, candidates, _) => Draggable<String>(
        data: section.id,
        feedback: Material(elevation: 4, child: Padding(padding: const EdgeInsets.all(8), child: Text(section.title))),
        child: Container(
          color: candidates.isNotEmpty ? Theme.of(context).colorScheme.primaryContainer : null,
          child: tile,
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
    final move = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('This section still has questions'),
        content: const Text('Move its questions (and those in its subsections) somewhere else first, then delete it.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Move them to…')),
        ],
      ),
    );
    if (move != true || !context.mounted) return;
    final inside = bank.sectionAndDescendants(section.id);
    final target = await pickSection(context, bank, exclude: inside);
    if (target == null) return;
    final ids = {for (final q in bank.allQuestions) if (inside.contains(q.sectionId)) q.id};
    final c = ref.read(authorControllerProvider.notifier);
    await c.apply((e) => e.moveQuestions(result.folder, ids, target));
    await c.apply((e) => e.deleteSection(result.folder, section.id));
  }
}

/// Asks for one line of text.
Future<String?> askText(BuildContext context, {required String title, required String label, String initial = ''}) {
  final controller = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: 400,
        child: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(labelText: label),
          onSubmitted: (v) => Navigator.pop(context, v.trim().isEmpty ? null : v.trim()),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: () => Navigator.pop(context, controller.text.trim().isEmpty ? null : controller.text.trim()),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}

/// Picks a section of [bank], leaving out [exclude].
Future<String?> pickSection(BuildContext context, Bank bank, {Set<String> exclude = const {}}) => showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Choose a section'),
        children: [
          for (final (s, depth) in sectionsWithDepth(bank))
            if (!exclude.contains(s.id))
              SimpleDialogOption(
                padding: EdgeInsets.fromLTRB(24.0 + depth * 18, 10, 24, 10),
                onPressed: () => Navigator.pop(context, s.id),
                child: Text(s.title),
              ),
        ],
      ),
    );
