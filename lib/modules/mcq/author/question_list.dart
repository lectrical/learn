import 'package:bank_format/bank_format.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/dialogs.dart';
import 'author_controller.dart';
import 'bank_tree.dart';
import 'tag_picker.dart';

/// Middle pane: the questions in the selected section, or search results
/// across the bank. Ctrl-click or Shift-click to select several.
class QuestionList extends ConsumerWidget {
  const QuestionList({super.key, required this.searchFocus});

  final FocusNode searchFocus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(authorControllerProvider);
    final c = ref.read(authorControllerProvider.notifier);
    final result = state.current;
    final bank = result?.bank;
    final colours = context.colours;
    final type = context.theme.typography.body;
    if (bank == null) return Center(child: Text('Choose a bank', style: TextStyle(color: colours.mutedText)));

    final problemsByLine = <String, int>{};
    for (final i in result!.issues) {
      problemsByLine[i.file] = (problemsByLine[i.file] ?? 0) + 1;
    }
    bool hasErrors(Question q) =>
        questionProblems(q).isNotEmpty || q.id.isEmpty || (q.image != null && result.issues.any((i) => i.message.endsWith(q.image!)));

    final term = state.search.trim().toLowerCase();
    var questions = term.isEmpty
        ? (bank.questionsBySection[state.sectionId] ?? const <Question>[])
        : [
            for (final q in bank.allQuestions)
              if (q.question.toLowerCase().contains(term) ||
                  q.id == term ||
                  q.tags.any((t) => t.toLowerCase() == term || _titles(bank, t).any((s) => s.contains(term))) ||
                  q.labels.any((l) => l.toLowerCase().contains(term)))
                q,
          ];
    if (state.filters.contains(AuthorFilter.hasErrors)) questions = questions.where(hasErrors).toList();
    if (state.filters.contains(AuthorFilter.noExplanation)) questions = questions.where((q) => q.explanation == null).toList();
    if (state.filters.contains(AuthorFilter.noHint)) questions = questions.where((q) => q.hint == null).toList();
    if (state.filters.contains(AuthorFilter.unchecked)) {
      questions = questions.where((q) => q.labels.contains(draftLabel)).toList();
    }
    final ids = [for (final q in questions) q.id];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
          child: Row(children: [
            Expanded(
              child: FTextField(
                focusNode: searchFocus,
                hint: bank.hasTagLists
                    ? 'Search text, topic, skill, label or id (Ctrl+F)'
                    : 'Search text, tag, label or id (Ctrl+F)',
                control: .managed(onChange: (v) => c.setSearch(v.text)),
                prefixBuilder: (context, style, variants) => const Padding(
                  padding: EdgeInsetsDirectional.only(start: 10),
                  child: Icon(FLucideIcons.search, size: 16),
                ),
              ),
            ),
            const SizedBox(width: 8),
            FButton.icon(
              variant: .primary,
              semanticsLabel: 'New question (Ctrl+N)',
              onPress: state.sectionId == null ? null : c.newQuestion,
              child: const Icon(FLucideIcons.plus),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Wrap(spacing: 6, runSpacing: 6, children: [
            for (final (f, label) in const [
              (AuthorFilter.hasErrors, 'Has errors'),
              (AuthorFilter.noExplanation, 'No explanation'),
              (AuthorFilter.noHint, 'No hint'),
              (AuthorFilter.unchecked, 'Unchecked drafts'),
            ])
              ChoicePill(label: label, selected: state.filters.contains(f), onPress: () => c.toggleFilter(f)),
          ]),
        ),
        if (state.selectedIds.isNotEmpty)
          Container(
            color: colours.picked(colours.midShade),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            // Goes onto a second line when there isn't room.
            child: Wrap(crossAxisAlignment: WrapCrossAlignment.center, alignment: WrapAlignment.end, children: [
              Text('${state.selectedIds.length} selected', style: TextStyle(color: colours.text)),
              const SizedBox(width: 8),
              for (final (name, action) in [
                ('Move', () => _move(context, ref, bank)),
                ('Tag', () => _tag(context, ref, bank)),
                ('Mark checked', () => _markChecked(ref)),
                ('Delete', () => _delete(context, ref)),
              ])
                FButton(variant: .ghost, size: .sm, mainAxisSize: MainAxisSize.min, onPress: action, child: Text(name)),
              FButton.icon(
                variant: .ghost,
                size: .sm,
                semanticsLabel: 'Clear selection',
                onPress: c.clearSelection,
                child: const Icon(FLucideIcons.x),
              ),
            ]),
          ),
        Container(height: 1, color: colours.border),
        Expanded(
          child: questions.isEmpty
              ? Center(
                  child: Text(term.isEmpty ? 'No questions in this section yet' : 'No matches', style: TextStyle(color: colours.mutedText)),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  itemCount: questions.length,
                  itemBuilder: (context, i) {
                    final q = questions[i];
                    final ticked = state.selectedIds.contains(q.id);
                    final current = state.questionId == q.id;
                    return FTappable(
                      selected: current,
                      onPress: () {
                        final keys = HardwareKeyboard.instance;
                        if (keys.isControlPressed) {
                          c.toggleSelected(q.id);
                        } else if (keys.isShiftPressed && state.questionId != null && ids.contains(state.questionId)) {
                          final a = ids.indexOf(state.questionId!);
                          c.toggleSelected(q.id, rangeFrom: ids.sublist(a < i ? a : i, (a < i ? i : a) + 1));
                        } else {
                          c.clearSelection();
                          c.selectQuestion(q.id);
                        }
                      },
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: current || ticked ? colours.picked(colours.midShade) : null,
                          borderRadius: corners,
                        ),
                        child: Row(children: [
                          if (ticked) ...[
                            Icon(FLucideIcons.squareCheck, size: 18, color: colours.primaryText),
                            const SizedBox(width: 8),
                          ],
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(q.question.split('\n').first,
                                  maxLines: 2, overflow: TextOverflow.ellipsis, style: type.sm.copyWith(color: colours.text)),
                              const SizedBox(height: 2),
                              Row(children: [
                                Text(q.id.isEmpty ? '(no id)' : q.id, style: type.xs.copyWith(color: colours.mutedText)),
                                const SizedBox(width: 8),
                                if (hasErrors(q))
                                  FTooltip(
                                    tipBuilder: (context, _) => const Text('Has errors'),
                                    child: Icon(FLucideIcons.circleAlert, size: 14, color: colours.wrong),
                                  ),
                                if (q.explanation == null)
                                  FTooltip(
                                    tipBuilder: (context, _) => const Text('No explanation'),
                                    child: Icon(FLucideIcons.fileQuestion, size: 14, color: colours.mutedText),
                                  ),
                                if (q.hint == null)
                                  FTooltip(
                                    tipBuilder: (context, _) => const Text('No hint'),
                                    child: Icon(FLucideIcons.lightbulbOff, size: 14, color: colours.mutedText),
                                  ),
                              ]),
                            ]),
                          ),
                        ]),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Future<void> _move(BuildContext context, WidgetRef ref, Bank bank) async {
    final target = await pickSection(context, bank);
    if (target == null) return;
    final c = ref.read(authorControllerProvider.notifier);
    final ids = ref.read(authorControllerProvider).selectedIds;
    await c.apply((e) => e.moveQuestions(bank.folder, ids, target));
    c.clearSelection();
  }

  /// The title of the topic or skill [id], and of the topic it is inside.
  static Iterable<String> _titles(Bank bank, String id) => [
    for (final t in [...bank.topics, ...bank.skills])
      if (t.id == id || t.children.any((c) => c.id == id)) ...[
        t.title.toLowerCase(),
        for (final c in t.children)
          if (c.id == id) c.title.toLowerCase(),
      ],
  ];

  Future<void> _tag(BuildContext context, WidgetRef ref, Bank bank) async {
    final tag = bank.hasTagLists
        ? await pickTag(context, bank)
        : (await askText(context, title: 'Add a tag', label: 'Tag (e.g. earthing)'))?.toLowerCase().replaceAll(' ', '-');
    if (tag == null) return;
    final c = ref.read(authorControllerProvider.notifier);
    final s = ref.read(authorControllerProvider);
    await c.apply((e) => e.tagQuestions(s.folder!, s.selectedIds, tag));
  }

  /// Takes the draft label off the selected questions. Ones that aren't drafts are left as they are.
  Future<void> _markChecked(WidgetRef ref) async {
    final c = ref.read(authorControllerProvider.notifier);
    final s = ref.read(authorControllerProvider);
    await c.apply((e) => e.removeLabel(s.folder!, draftLabel, ids: s.selectedIds));
    c.clearSelection();
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final s = ref.read(authorControllerProvider);
    final ok = await confirmDialog(
      context,
      title: 'Delete ${s.selectedIds.length} question(s)?',
      body: 'Learners keep their past results, but the questions disappear from the bank.',
      confirm: 'Delete',
      destructive: true,
    );
    if (!ok) return;
    final c = ref.read(authorControllerProvider.notifier);
    await c.apply((e) => e.deleteQuestions(s.folder!, s.selectedIds));
    c.clearSelection();
  }
}
