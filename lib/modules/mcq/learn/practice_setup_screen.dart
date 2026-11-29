import 'package:bank_format/bank_format.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/session_repository.dart';
import '../engine/selection.dart';
import 'mcq_providers.dart';
import 'start_session.dart';

/// Choosing what to practise: sections, how many, order, filters and timer.
class PracticeSetupScreen extends ConsumerStatefulWidget {
  const PracticeSetupScreen({super.key, required this.bankId, this.sectionIds, this.filter});

  final String bankId;

  /// Sections to start ticked (null = all).
  final List<String>? sectionIds;

  /// `wrong` or `bookmarked` to start with that filter on.
  final String? filter;

  @override
  ConsumerState<PracticeSetupScreen> createState() => _PracticeSetupScreenState();
}

class _PracticeSetupScreenState extends ConsumerState<PracticeSetupScreen> {
  static const counts = <int?>[10, 20, 30, 50, null];
  static const timers = <int?>[null, 10, 20, 30];

  Set<String>? _selected;
  int? _count = 20;
  bool _random = true;
  late bool _onlyUnanswered = false;
  late bool _onlyWrong = widget.filter == 'wrong';
  late bool _onlyBookmarked = widget.filter == 'bookmarked';
  final _difficulties = <int>{};
  final _tags = <String>{};
  int? _timerMinutes;

  Set<String> _initialSelection(Bank bank) {
    final ids = widget.sectionIds;
    if (ids == null || ids.isEmpty) return {for (final s in bank.flatSections) s.id};
    return {for (final id in ids) ...bank.sectionAndDescendants(id)};
  }

  void _toggleSection(Bank bank, String id, bool on) {
    setState(() {
      final ids = bank.sectionAndDescendants(id);
      on ? _selected!.addAll(ids) : _selected!.removeAll(ids);
    });
  }

  QuestionFilter get _filter => QuestionFilter(
        onlyUnanswered: _onlyUnanswered,
        onlyWrongLastTime: _onlyWrong,
        onlyBookmarked: _onlyBookmarked,
        difficulties: _difficulties,
        tags: _tags,
      );

  Future<void> _start(Bank bank, LearnerHistory history) async {
    final result = pickQuestions(
      bank,
      [SectionRequest(sectionIds: _selected!, count: _count)],
      filter: _filter,
      history: history,
      random: _random,
    );
    await startSession(
      context,
      ref,
      mode: SessionMode.practice,
      bankId: bank.meta.id,
      title: 'Practice — ${bank.meta.title}',
      picked: result.picked,
      limitSeconds: _timerMinutes == null ? null : _timerMinutes! * 60,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bankAsync = ref.watch(bankByIdProvider(widget.bankId));
    final historyAsync = ref.watch(historyProvider(widget.bankId));
    final bank = bankAsync.value;
    final history = historyAsync.value;
    if (bank == null || history == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Practice')),
        body: Center(
          child: bankAsync.isLoading || historyAsync.isLoading
              ? const CircularProgressIndicator()
              : const Text('This bank is not available.'),
        ),
      );
    }
    _selected ??= _initialSelection(bank);
    final available = pickQuestions(bank, [SectionRequest(sectionIds: _selected!)], filter: _filter, history: history, random: false)
        .picked
        .length;
    final tags = {for (final q in bank.allQuestions) ...q.tags}.toList()..sort();
    final colour = bankColour(bank.meta.colour);
    final text = Theme.of(context).textTheme;

    String? warning;
    if (available == 0) {
      warning = 'No questions match these choices';
    } else if (_count != null && available < _count!) {
      warning = 'Only $available available — the session will have $available questions';
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Practice — ${bank.meta.title}'),
        backgroundColor: colour,
        foregroundColor: onColour(colour),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Sections', style: text.titleMedium),
          for (final (s, depth) in sectionsWithDepth(bank))
            CheckboxListTile(
              dense: true,
              contentPadding: EdgeInsets.only(left: depth * 20.0),
              controlAffinity: ListTileControlAffinity.leading,
              value: _selected!.contains(s.id),
              title: Text(s.title),
              onChanged: (on) => _toggleSection(bank, s.id, on ?? false),
            ),
          const Divider(height: 24),
          Text('How many questions', style: text.titleMedium),
          Wrap(spacing: 8, children: [
            for (final c in counts)
              ChoiceChip(
                label: Text(c == null ? 'All' : '$c'),
                selected: _count == c,
                onSelected: (_) => setState(() => _count = c),
              ),
          ]),
          const SizedBox(height: 16),
          Text('Order', style: text.titleMedium),
          const SizedBox(height: 4),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Random'), icon: Icon(Icons.shuffle)),
              ButtonSegment(value: false, label: Text('In order'), icon: Icon(Icons.format_list_numbered)),
            ],
            selected: {_random},
            onSelectionChanged: (v) => setState(() => _random = v.first),
          ),
          const SizedBox(height: 16),
          Text('Only include', style: text.titleMedium),
          Wrap(spacing: 8, runSpacing: 4, children: [
            FilterChip(
              label: const Text('Unanswered'),
              selected: _onlyUnanswered,
              onSelected: (v) => setState(() => _onlyUnanswered = v),
            ),
            FilterChip(
              label: const Text('Wrong last time'),
              selected: _onlyWrong,
              onSelected: (v) => setState(() => _onlyWrong = v),
            ),
            FilterChip(
              label: const Text('Bookmarked'),
              selected: _onlyBookmarked,
              onSelected: (v) => setState(() => _onlyBookmarked = v),
            ),
            for (final (d, label) in const [(1, 'Easy'), (2, 'Medium'), (3, 'Hard')])
              FilterChip(
                label: Text(label),
                selected: _difficulties.contains(d),
                onSelected: (v) => setState(() => v ? _difficulties.add(d) : _difficulties.remove(d)),
              ),
          ]),
          if (tags.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 4, children: [
              for (final t in tags)
                FilterChip(
                  label: Text('#$t'),
                  selected: _tags.contains(t),
                  onSelected: (v) => setState(() => v ? _tags.add(t) : _tags.remove(t)),
                ),
            ]),
          ],
          const SizedBox(height: 16),
          Text('Timer', style: text.titleMedium),
          Wrap(spacing: 8, children: [
            for (final m in timers)
              ChoiceChip(
                label: Text(m == null ? 'Off' : '$m min'),
                selected: _timerMinutes == m,
                onSelected: (_) => setState(() => _timerMinutes = m),
              ),
          ]),
          const SizedBox(height: 24),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('$available questions available', textAlign: TextAlign.center),
              if (warning != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    warning,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: available == 0 ? null : () => _start(bank, history),
                child: const Text('Start'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens practice setup for [bankId] (used by quick actions).
void openPractice(BuildContext context, String bankId, {String? filter, String? section}) {
  final query = <String, String>{'filter': ?filter, 'sections': ?section};
  context.push(Uri(path: '/mcq/bank/$bankId/practice', queryParameters: query.isEmpty ? null : query).toString());
}
