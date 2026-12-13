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
import 'tick_box.dart';

/// Middle pane: the questions in the selected section, or search results
/// across the bank. Tick a question's box (or Ctrl-click, or Shift-click for a
/// run) to select several; the box at the top ticks every question on show.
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
        if (questions.isNotEmpty || state.selectedIds.isNotEmpty) _selectionBar(context, ref, bank, ids),
        Container(height: 1, color: colours.border),
        Expanded(
          child: questions.isEmpty
              ? Center(
                  child: Text(
                    term.isEmpty ? 'No questions in this section yet' : 'No matches',
                    style: TextStyle(color: colours.mutedText),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  itemCount: questions.length,
                  itemBuilder: (context, i) {
                    final q = questions[i];
                    return FTappable(
                      selected: state.questionId == q.id,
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
                      child: _QuestionCard(
                        question: q,
                        ticked: state.selectedIds.contains(q.id),
                        open: state.questionId == q.id,
                        hasErrors: hasErrors(q),
                        onTick: () => c.toggleSelected(q.id),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  /// "Select all" for the questions on show, then what can be done to the
  /// ticked ones. It is shaded and edged plainly, unlike a ticked card.
  Widget _selectionBar(BuildContext context, WidgetRef ref, Bank bank, List<String> shown) {
    final state = ref.watch(authorControllerProvider);
    final c = ref.read(authorControllerProvider.notifier);
    final colours = context.colours;
    final ticked = shown.where(state.selectedIds.contains).length;
    final count = state.selectedIds.length;
    return Container(
      key: const Key('selection-bar'),
      margin: const EdgeInsets.fromLTRB(6, 0, 6, 8),
      padding: const EdgeInsets.only(right: 4),
      decoration: BoxDecoration(
        color: colours.deepShade,
        border: Border.all(color: colours.border),
        borderRadius: corners,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const SizedBox(width: _markWidth),
            TickBox(
              key: const Key('select-all'),
              value: shown.isEmpty || ticked == 0 ? false : (ticked == shown.length ? true : null),
              semanticsLabel: 'Select all',
              onPress: shown.isEmpty ? null : () => c.toggleAll(shown),
            ),
            Expanded(
              child: Text(
                count == 0 ? 'Select all' : '$count selected',
                style: context.theme.typography.body.sm.copyWith(color: colours.text, fontWeight: FontWeight.w600),
              ),
            ),
            if (count > 0)
              FButton.icon(
                variant: .ghost,
                size: .sm,
                semanticsLabel: 'Clear selection',
                onPress: c.clearSelection,
                child: const Icon(FLucideIcons.x),
              ),
          ]),
          if (count > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 0, 6),
              // Goes onto a second line when there isn't room.
              child: Wrap(spacing: 4, runSpacing: 4, children: [
                for (final (name, action) in [
                  ('Move', () => _move(context, ref, bank)),
                  ('Tag', () => _tag(context, ref, bank)),
                  ('Mark checked', () => _markChecked(ref)),
                  ('Delete', () => _delete(context, ref)),
                ])
                  FButton(
                    variant: .outline,
                    size: .sm,
                    mainAxisSize: MainAxisSize.min,
                    onPress: action,
                    child: Text(name),
                  ),
              ]),
            ),
        ],
      ),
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

/// The slot at the left of a card for the mark beside the open question.
const _markWidth = 4.0;

/// One question in the list. A ticked one has a tick, a thicker edge in the
/// chosen colour and a wash of it; the one open in the editor has a mark at
/// its left.
class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.question,
    required this.ticked,
    required this.open,
    required this.hasErrors,
    required this.onTick,
  });

  final Question question;
  final bool ticked;
  final bool open;
  final bool hasErrors;
  final VoidCallback onTick;

  @override
  Widget build(BuildContext context) {
    final colours = context.colours;
    final type = context.theme.typography.body;
    final q = question;
    return Container(
      key: Key('question-card-${q.id}'),
      margin: const EdgeInsets.fromLTRB(6, 0, 6, 6),
      // The thicker edge takes the place of padding, so nothing moves when ticked.
      padding: EdgeInsets.all(ticked ? 0 : 1),
      decoration: BoxDecoration(
        color: ticked ? colours.picked(colours.card) : colours.card,
        border: Border.all(color: ticked ? colours.primary : colours.border, width: ticked ? 2 : 1),
        borderRadius: corners,
      ),
      child: Row(children: [
        SizedBox(
          width: _markWidth,
          child: open
              ? Container(
                  key: const Key('open-marker'),
                  height: 28,
                  decoration: BoxDecoration(color: colours.primary, borderRadius: corners),
                )
              : null,
        ),
        TickBox(key: Key('tick-${q.id}'), value: ticked, semanticsLabel: 'Select ${q.id}', onPress: onTick),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(0, 8, 10, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(q.question.split('\n').first,
                  maxLines: 2, overflow: TextOverflow.ellipsis, style: type.sm.copyWith(color: colours.text)),
              const SizedBox(height: 2),
              Row(children: [
                Text(q.id.isEmpty ? '(no id)' : q.id, style: type.xs.copyWith(color: colours.mutedText)),
                const SizedBox(width: 8),
                if (hasErrors)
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
        ),
      ]),
    );
  }
}
