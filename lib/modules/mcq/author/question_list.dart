import 'package:bank_format/bank_format.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'author_controller.dart';
import 'bank_tree.dart';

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
    final scheme = Theme.of(context).colorScheme;
    if (bank == null) return const Center(child: Text('Choose a bank'));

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
              if (q.question.toLowerCase().contains(term) || q.id == term || q.tags.any((t) => t.toLowerCase() == term)) q,
          ];
    if (state.filters.contains(AuthorFilter.hasErrors)) questions = questions.where(hasErrors).toList();
    if (state.filters.contains(AuthorFilter.noExplanation)) questions = questions.where((q) => q.explanation == null).toList();
    if (state.filters.contains(AuthorFilter.noHint)) questions = questions.where((q) => q.hint == null).toList();
    final ids = [for (final q in questions) q.id];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
          child: Row(children: [
            Expanded(
              child: TextField(
                focusNode: searchFocus,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Search text, tag or id (Ctrl+F)',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                onChanged: c.setSearch,
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              tooltip: 'New question (Ctrl+N)',
              icon: const Icon(Icons.add),
              onPressed: state.sectionId == null ? null : c.newQuestion,
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Wrap(spacing: 6, children: [
            for (final (f, label) in const [
              (AuthorFilter.hasErrors, 'Has errors'),
              (AuthorFilter.noExplanation, 'No explanation'),
              (AuthorFilter.noHint, 'No hint'),
            ])
              FilterChip(label: Text(label), selected: state.filters.contains(f), onSelected: (_) => c.toggleFilter(f)),
          ]),
        ),
        if (state.selectedIds.isNotEmpty)
          Container(
            color: scheme.secondaryContainer,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(children: [
              Text('${state.selectedIds.length} selected'),
              const Spacer(),
              TextButton(onPressed: () => _move(context, ref, bank), child: const Text('Move')),
              TextButton(onPressed: () => _tag(context, ref), child: const Text('Tag')),
              TextButton(onPressed: () => _delete(context, ref), child: const Text('Delete')),
              IconButton(tooltip: 'Clear selection', icon: const Icon(Icons.close), onPressed: c.clearSelection),
            ]),
          ),
        const Divider(height: 1),
        Expanded(
          child: questions.isEmpty
              ? Center(child: Text(term.isEmpty ? 'No questions in this section yet' : 'No matches'))
              : ListView.builder(
                  itemCount: questions.length,
                  itemBuilder: (context, i) {
                    final q = questions[i];
                    final selected = state.selectedIds.contains(q.id);
                    return ListTile(
                      dense: true,
                      selected: state.questionId == q.id,
                      leading: selected ? Icon(Icons.check_box, color: scheme.primary) : null,
                      title: Text(q.question.split('\n').first, maxLines: 2, overflow: TextOverflow.ellipsis),
                      subtitle: Row(children: [
                        Text(q.id.isEmpty ? '(no id)' : q.id, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant)),
                        const SizedBox(width: 8),
                        if (hasErrors(q)) Tooltip(message: 'Has errors', child: Icon(Icons.error, size: 14, color: scheme.error)),
                        if (q.explanation == null) const Tooltip(message: 'No explanation', child: Icon(Icons.notes, size: 14)),
                        if (q.hint == null) const Tooltip(message: 'No hint', child: Icon(Icons.lightbulb_outline, size: 14)),
                      ]),
                      onTap: () {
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

  Future<void> _tag(BuildContext context, WidgetRef ref) async {
    final tag = await askText(context, title: 'Add a tag', label: 'Tag (e.g. earthing)');
    if (tag == null) return;
    final c = ref.read(authorControllerProvider.notifier);
    final s = ref.read(authorControllerProvider);
    await c.apply((e) => e.tagQuestions(s.folder!, s.selectedIds, tag.toLowerCase().replaceAll(' ', '-')));
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final s = ref.read(authorControllerProvider);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete ${s.selectedIds.length} question(s)?'),
        content: const Text('Learners keep their past results, but the questions disappear from the bank.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    final c = ref.read(authorControllerProvider.notifier);
    await c.apply((e) => e.deleteQuestions(s.folder!, s.selectedIds));
    c.clearSelection();
  }
}
