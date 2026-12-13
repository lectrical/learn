import 'package:bank_format/bank_format.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/palette.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/dialogs.dart';
import '../learn/mcq_providers.dart';
import 'author_controller.dart';
import 'bank_editor.dart';
import 'csv_import.dart';

/// How far each level of the tree is indented, and the width of a fold arrow.
const treeStep = 20.0;

/// The space at each side of the tree.
const treeEdge = 6.0;

/// The slot at the left of each row for the mark beside the chosen section.
const _markWidth = 4.0;

/// The slot for each row's question count, so the counts line up.
const _countWidth = 40.0;

/// Left pane: banks and their sections, laid out like a menu. A bank is a
/// heading. A section that holds other sections is a category, shown as a
/// folder that folds away; the rest are pages. Each level is indented further,
/// with guide lines down the side, and ends with a row for adding a section at
/// that level. Drag a section onto another to move it inside, or onto a bank
/// to move it to the top level.
class BankTree extends ConsumerStatefulWidget {
  const BankTree({super.key});

  @override
  ConsumerState<BankTree> createState() => _BankTreeState();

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

  /// Asks for a title, then adds a section at the top level of the bank, or
  /// inside [parent].
  static Future<void> _addSection(BuildContext context, WidgetRef ref, LoadResult r, {SectionDef? parent}) async {
    final title = await askText(
      context,
      title: parent == null ? 'New section in ${r.bank?.meta.title ?? r.folder}' : 'New section inside ${parent.title}',
      body: parent == null
          ? 'It goes at the top level of the bank. Add sections inside it later to make it a category.'
          : '${parent.title} becomes a category (a folder) holding it.',
      label: 'Section title',
    );
    if (title == null) return;
    await ref.read(authorControllerProvider.notifier).apply((e) => e.addSection(r.folder, title, parentId: parent?.id));
  }

  static Future<void> _bankAction(BuildContext context, WidgetRef ref, LoadResult r, String action) async {
    final c = ref.read(authorControllerProvider.notifier);
    final name = r.folder.split('/').last;
    switch (action) {
      case 'section':
        await _addSection(context, ref, r);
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

class _BankTreeState extends ConsumerState<BankTree> {
  /// Banks and categories folded away: a bank's folder, or "folder/section id".
  final _folded = <String>{};

  void _toggleFold(String key) => setState(() => _folded.contains(key) ? _folded.remove(key) : _folded.add(key));

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authorControllerProvider);
    final colours = context.colours;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [
              for (final r in state.banks)
                Padding(
                  key: ValueKey(r.folder),
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: _bankRows(context, state, r)),
                ),
            ],
          ),
        ),
        Container(height: 1, color: colours.border),
        Padding(
          padding: const EdgeInsets.all(8),
          child: FButton(
            variant: .outline,
            onPress: () => BankTree._newBank(context, ref),
            prefix: const Icon(FLucideIcons.plus),
            child: const Text('New bank'),
          ),
        ),
      ],
    );
  }

  /// A bank's heading, then (unless folded) its sections and a row for adding one.
  List<Widget> _bankRows(BuildContext context, AuthorState state, LoadResult r) {
    final colours = context.colours;
    final type = context.theme.typography.body;
    final name = r.folder.split('/').last;
    final bank = r.bank;
    final title = bank?.meta.title ?? r.folder;
    final folded = _folded.contains(r.folder);
    return [
      DragTarget<String>(
        key: Key('tree-bank-$name'),
        onAcceptWithDetails: (d) => BankTree._move(context, ref, r.folder, d.data, null),
        builder: (context, candidates, _) => _TreeRow(
          depth: 0,
          heading: true,
          highlighted: candidates.isNotEmpty,
          onPress: () => ref.read(authorControllerProvider.notifier).selectBank(r.folder),
          fold: _FoldArrow(
            key: Key('fold-bank-$name'),
            title: title,
            folded: folded,
            onPress: () => _toggleFold(r.folder),
          ),
          icon: Center(child: ColourDot(colour: bankColour(bank?.meta.colour ?? '#999999'), size: 12)),
          title: _Title(title, style: type.md.copyWith(fontWeight: FontWeight.w700, color: colours.text)),
          trailing: [
            if (r.issues.isNotEmpty)
              FTooltip(
                tipBuilder: (context, _) => Text('${r.issues.length} problem(s)'),
                child: Icon(FLucideIcons.circleAlert, size: 14, color: colours.wrong),
              ),
            _Count(key: Key('bank-count-$name'), count: bank?.allQuestions.length ?? 0),
            ActionsMenu(
              key: Key('bank-menu-$name'),
              label: 'Bank actions',
              actions: [
                ('Add section', () => BankTree._bankAction(context, ref, r, 'section')),
                ('Mock test papers', () => BankTree._bankAction(context, ref, r, 'tests')),
                ('Bank settings', () => BankTree._bankAction(context, ref, r, 'settings')),
                ('Question coverage', () => BankTree._bankAction(context, ref, r, 'coverage')),
                ('Mark all drafts checked', () => BankTree._bankAction(context, ref, r, 'checkAll')),
                ('Import CSV', () => BankTree._bankAction(context, ref, r, 'csv')),
              ],
            ),
          ],
        ),
      ),
      if (bank != null && !folded) ...[
        ..._sectionRows(state, r, bank.sections, 1),
        _AddRow(
          key: Key('add-section-$name'),
          depth: 1,
          semanticsLabel: 'Add a section to $title',
          onPress: () => BankTree._addSection(context, ref, r),
        ),
      ],
    ];
  }

  /// [sections] at [depth], each followed (unless folded) by what is inside it.
  List<Widget> _sectionRows(AuthorState state, LoadResult r, List<SectionDef> sections, int depth) => [
    for (final s in sections) ...[
      _SectionRow(
        key: Key('tree-section-${s.id}'),
        result: r,
        section: s,
        depth: depth,
        selected: state.folder == r.folder && state.sectionId == s.id,
        folded: _folded.contains('${r.folder}/${s.id}'),
        onFold: () => _toggleFold('${r.folder}/${s.id}'),
      ),
      if (s.children.isNotEmpty && !_folded.contains('${r.folder}/${s.id}')) ...[
        ..._sectionRows(state, r, s.children, depth + 1),
        _AddRow(
          key: Key('add-inside-${s.id}'),
          depth: depth + 1,
          semanticsLabel: 'Add a section inside ${s.title}',
          onPress: () => BankTree._addSection(context, ref, r, parent: s),
        ),
      ],
    ],
  ];
}

/// One row of the tree. [depth] is 0 for a bank, 1 for its top-level sections,
/// and one more for each level inside. The row is indented by its depth, with a
/// guide line for each level above; everything after the title sits in
/// fixed-width slots, so counts and menus line up down the tree.
class _TreeRow extends StatelessWidget {
  const _TreeRow({
    required this.depth,
    required this.fold,
    required this.icon,
    required this.title,
    this.trailing = const [],
    this.onPress,
    this.semanticsLabel,
    this.selected = false,
    this.highlighted = false,
    this.heading = false,
  });

  final int depth;

  /// The fold arrow, or an empty slot the same size.
  final Widget fold;
  final Widget icon;
  final Widget title;
  final List<Widget> trailing;
  final VoidCallback? onPress;
  final String? semanticsLabel;

  /// The chosen section: shaded, with a mark at its left.
  final bool selected;

  /// Something is being dragged over it.
  final bool highlighted;

  /// A bank: a filled, edged heading.
  final bool heading;

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    return CustomPaint(
      painter: TreeGuides(levels: depth, colour: c.mutedText.withValues(alpha: 0.35)),
      child: Padding(
        padding: EdgeInsets.fromLTRB(treeEdge + depth * treeStep, 1, treeEdge, 1),
        child: FTappable(
          selected: selected,
          onPress: onPress,
          semanticsLabel: semanticsLabel,
          builder: (context, variants, _) {
            return DecoratedBox(
              decoration: BoxDecoration(
                color: _fill(c, hovered: variants.contains(FTappableVariant.hovered)),
                borderRadius: corners,
                border: heading ? Border.all(color: c.border) : null,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: heading ? 48 : 40),
                child: Row(
                  children: [
                    SizedBox(
                      width: _markWidth,
                      child: selected
                          ? Container(
                              key: const Key('chosen-marker'),
                              height: 20,
                              decoration: BoxDecoration(color: c.primary, borderRadius: corners),
                            )
                          : null,
                    ),
                    fold,
                    SizedBox(width: 16, child: icon),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: title),
                    ),
                    ...trailing,
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  /// What fills the row: something dragged over it, the chosen section, a bank
  /// heading, the row under the mouse, or nothing.
  Color? _fill(AppPalette c, {required bool hovered}) {
    if (highlighted) return c.tint(c.primary);
    if (selected) return c.picked(c.deepShade);
    if (heading) return c.background;
    if (hovered) return c.midShade;
    return null;
  }
}

/// A row's title: two lines at most, and the whole of it on hover.
class _Title extends StatelessWidget {
  const _Title(this.text, {required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => FTooltip(
    tipBuilder: (context, _) => ConstrainedBox(constraints: const BoxConstraints(maxWidth: 360), child: Text(text)),
    child: Text(text, maxLines: 2, overflow: TextOverflow.ellipsis, style: style.copyWith(height: 1.3)),
  );
}

/// A row's question count, in a slot of its own.
class _Count extends StatelessWidget {
  const _Count({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: _countWidth,
    child: Text(
      '$count',
      textAlign: TextAlign.right,
      style: context.theme.typography.body.xs.copyWith(color: context.colours.mutedText),
    ),
  );
}

/// The arrow that folds a bank or category away, and opens it again.
class _FoldArrow extends StatelessWidget {
  const _FoldArrow({super.key, required this.title, required this.folded, required this.onPress});

  final String title;
  final bool folded;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) => FTappable(
    onPress: onPress,
    semanticsLabel: folded ? 'Open $title' : 'Fold $title',
    semanticsExpanded: !folded,
    child: SizedBox(
      width: treeStep,
      height: 36,
      child: Icon(
        folded ? FLucideIcons.chevronRight : FLucideIcons.chevronDown,
        size: 16,
        color: context.colours.mutedText,
      ),
    ),
  );
}

/// The last row of a level: adds a section there.
class _AddRow extends StatelessWidget {
  const _AddRow({super.key, required this.depth, required this.semanticsLabel, required this.onPress});

  final int depth;
  final String semanticsLabel;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    return _TreeRow(
      depth: depth,
      onPress: onPress,
      semanticsLabel: semanticsLabel,
      fold: const SizedBox(width: treeStep),
      icon: Icon(FLucideIcons.plus, size: 16, color: c.mutedText),
      title: Text('Add section', style: context.theme.typography.body.sm.copyWith(color: c.mutedText)),
    );
  }
}

class _SectionRow extends ConsumerWidget {
  const _SectionRow({
    super.key,
    required this.result,
    required this.section,
    required this.depth,
    required this.selected,
    required this.folded,
    required this.onFold,
  });

  final LoadResult result;
  final SectionDef section;
  final int depth;
  final bool selected;
  final bool folded;
  final VoidCallback onFold;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(authorControllerProvider.notifier);
    final colours = context.colours;
    final type = context.theme.typography.body;
    final bank = result.bank!;
    final count = bank.sectionAndDescendants(section.id).fold<int>(0, (n, id) => n + (bank.questionsBySection[id]?.length ?? 0));
    final category = section.children.isNotEmpty;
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
        child: _TreeRow(
          depth: depth,
          selected: selected,
          highlighted: candidates.isNotEmpty,
          onPress: () => c.selectSection(result.folder, section.id),
          fold: category
              ? _FoldArrow(key: Key('fold-${section.id}'), title: section.title, folded: folded, onPress: onFold)
              : const SizedBox(width: treeStep),
          icon: Icon(
            category ? (folded ? FLucideIcons.folder : FLucideIcons.folderOpen) : FLucideIcons.fileText,
            size: 16,
            color: colours.mutedText,
          ),
          title: _Title(
            section.title,
            style: type.sm.copyWith(color: colours.text, fontWeight: category ? FontWeight.w600 : FontWeight.w400),
          ),
          trailing: [
            _Count(key: Key('count-${section.id}'), count: count),
            ActionsMenu(
              key: Key('section-menu-${section.id}'),
              label: 'Section actions',
              actions: [
                ('Add section inside', () => BankTree._addSection(context, ref, result, parent: section)),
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

/// The guide lines beside a nested row: one for each level above it, each
/// running down under that level's fold arrow, so the rows of one level are
/// seen to belong together.
class TreeGuides extends CustomPainter {
  TreeGuides({required this.levels, required this.colour});

  final int levels;
  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = colour
      ..strokeWidth = 1;
    for (var level = 0; level < levels; level++) {
      final x = treeEdge + level * treeStep + _markWidth + treeStep / 2;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(TreeGuides old) => old.levels != levels || old.colour != colour;
}

/// Asks for one line of text. Returns null when cancelled or left empty.
Future<String?> askText(
  BuildContext context, {
  required String title,
  required String label,
  String? body,
  String initial = '',
}) async {
  final text = await textDialog(context, title: title, body: body, hint: label, initial: initial, confirm: 'OK');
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
