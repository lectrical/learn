import 'package:bank_format/bank_format.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/session_repository.dart';
import '../engine/selection.dart';
import '../../../core/app_theme.dart';
import '../../../core/layout.dart';
import '../../../core/widgets/app_page.dart';
import 'mcq_providers.dart';
import 'start_session.dart';
import 'widgets/section_checklist.dart';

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
      return AppPage(
        title: 'Practice',
        body: Center(
          child: bankAsync.isLoading || historyAsync.isLoading
              ? const FCircularProgress()
              : Text('This bank is not available.', style: TextStyle(color: context.colours.text)),
        ),
      );
    }
    _selected ??= _initialSelection(bank);
    final available = pickQuestions(bank, [SectionRequest(sectionIds: _selected!)], filter: _filter, history: history, random: false)
        .picked
        .length;
    final tags = {for (final q in bank.allQuestions) ...q.tags}.toList()..sort();
    final c = context.colours;
    final type = context.theme.typography.body;

    String? note;
    if (available == 0) {
      note = 'No questions match these choices';
    } else if (_count != null && available < _count!) {
      note = 'Only $available available — the session will have $available questions';
    }

    Widget pills(List<Widget> children) => Wrap(spacing: 8, runSpacing: 8, children: children);

    return AppPage(
      title: 'Practice',
      body: ListView(
        padding: pagePadding(context),
        children: [
          Text(bank.meta.title, style: type.md.copyWith(color: c.mutedText)),
          const SectionHeading('Sections'),
          SectionChecklist(bank: bank, selected: _selected!, onChanged: (id, on) => _toggleSection(bank, id, on)),
          const SectionHeading('How many questions'),
          pills([
            for (final n in counts)
              ChoicePill(label: n == null ? 'All' : '$n', selected: _count == n, onPress: () => setState(() => _count = n)),
          ]),
          const SectionHeading('Order'),
          pills([
            ChoicePill(
              label: 'Random',
              icon: FLucideIcons.shuffle,
              selected: _random,
              onPress: () => setState(() => _random = true),
            ),
            ChoicePill(
              label: 'In order',
              icon: FLucideIcons.listOrdered,
              selected: !_random,
              onPress: () => setState(() => _random = false),
            ),
          ]),
          const SectionHeading('Only include'),
          pills([
            ChoicePill(
              label: 'Unanswered',
              selected: _onlyUnanswered,
              onPress: () => setState(() => _onlyUnanswered = !_onlyUnanswered),
            ),
            ChoicePill(
              label: 'Wrong last time',
              selected: _onlyWrong,
              onPress: () => setState(() => _onlyWrong = !_onlyWrong),
            ),
            ChoicePill(
              label: 'Bookmarked',
              selected: _onlyBookmarked,
              onPress: () => setState(() => _onlyBookmarked = !_onlyBookmarked),
            ),
          ]),
          const SizedBox(height: 8),
          pills([
            for (final (d, label) in const [(1, 'Easy'), (2, 'Medium'), (3, 'Hard')])
              ChoicePill(
                label: label,
                selected: _difficulties.contains(d),
                onPress: () => setState(() => _difficulties.contains(d) ? _difficulties.remove(d) : _difficulties.add(d)),
              ),
          ]),
          if (tags.isNotEmpty) ...[
            const SizedBox(height: 8),
            pills([
              for (final t in tags)
                ChoicePill(
                  label: '#$t',
                  selected: _tags.contains(t),
                  onPress: () => setState(() => _tags.contains(t) ? _tags.remove(t) : _tags.add(t)),
                ),
            ]),
          ],
          const SectionHeading('Timer'),
          pills([
            for (final m in timers)
              ChoicePill(
                label: m == null ? 'Off' : '$m min',
                selected: _timerMinutes == m,
                onPress: () => setState(() => _timerMinutes = m),
              ),
          ]),
        ],
      ),
      footer: SafeArea(
        top: false,
        child: MaxWidth(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('$available questions available', textAlign: TextAlign.center, style: type.md.copyWith(color: c.text)),
                if (note != null) ...[
                  const SizedBox(height: 4),
                  AvailabilityNote(text: note, blocking: available == 0),
                ],
                const SizedBox(height: 12),
                FButton(
                  key: const Key('start-practice'),
                  onPress: available == 0 ? null : () => _start(bank, history),
                  child: const Text('Start'),
                ),
              ],
            ),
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
