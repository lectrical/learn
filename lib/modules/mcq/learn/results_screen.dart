import 'package:bank_format/bank_format.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme.dart';
import '../data/session_repository.dart';
import '../engine/scoring.dart';
import '../engine/selection.dart';
import 'mcq_providers.dart';
import 'start_session.dart';
import 'widgets/answer_card.dart';
import 'widgets/panels.dart';
import 'widgets/question_image.dart';

final _sessionViewProvider = FutureProvider.autoDispose.family<SessionView, String>(
  (ref, id) => ref.watch(sessionRepositoryProvider).load(id),
);

Score _scoreOf(SessionView v) => score(
      [for (final i in v.items) (isCorrect: i.isCorrect, sectionId: i.sectionId, hintUsed: i.hintUsed)],
      passMarkPercent: v.session.passMarkPercent,
    );

/// The score and breakdown after a session.
class ResultsScreen extends ConsumerWidget {
  const ResultsScreen({super.key, required this.sessionId, this.timeUp = false});

  final String sessionId;
  final bool timeUp;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewAsync = ref.watch(_sessionViewProvider(sessionId));
    final view = viewAsync.value;
    if (view == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final bank = ref.watch(bankByIdProvider(view.session.bankId)).value;
    final s = _scoreOf(view);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final colour = bankColour(bank?.meta.colour ?? '#F5A623');
    final passed = s.passed;
    final wrongIds = [
      for (var i = 0; i < view.items.length; i++)
        if (view.items[i].isCorrect != true) view.snapshots[i].questionId,
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(view.session.title),
        backgroundColor: colour,
        foregroundColor: onColour(colour),
        leading: IconButton(icon: const Icon(Icons.close), tooltip: 'Done', onPressed: () => context.go('/mcq')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (timeUp)
            Card(
              color: scheme.wrongContainer,
              child: const ListTile(leading: Icon(Icons.timer_off), title: Text("Time's up"), subtitle: Text('The test was submitted automatically.')),
            ),
          const SizedBox(height: 8),
          Center(child: Text('${s.correct} / ${s.total} (${s.percent.toStringAsFixed(1)}%)', style: text.displaySmall)),
          const SizedBox(height: 8),
          if (passed != null)
            Center(
              child: Chip(
                avatar: Icon(passed ? Icons.check_circle : Icons.cancel, color: passed ? scheme.correct : scheme.wrong),
                label: Text(passed ? 'Pass' : 'Fail'),
                backgroundColor: passed ? scheme.correctContainer : scheme.wrongContainer,
              ),
            ),
          if (passed != null)
            Center(child: Text('Pass mark ${view.session.passMarkPercent}%', style: text.bodySmall)),
          const SizedBox(height: 12),
          Center(
            child: Wrap(spacing: 16, children: [
              Text('Time taken: ${formatDuration(view.clock.elapsed(view.session.finishedAt ?? DateTime.now()))}'),
              if (view.mode == SessionMode.practice) Text('Hints used: ${s.hintsUsed}'),
            ]),
          ),
          if (s.bySection.length > 1) ...[
            const SizedBox(height: 20),
            Text('By section', style: text.titleMedium),
            for (final e in s.bySection.entries)
              _SectionBar(
                title: bank?.sectionById(e.key ?? '')?.title ?? (e.key == null ? 'Other' : '(deleted section)'),
                score: e.value,
              ),
          ],
          const SizedBox(height: 24),
          Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
            OutlinedButton.icon(
              onPressed: () => context.push('/mcq/session/$sessionId/review'),
              icon: const Icon(Icons.list),
              label: const Text('Review all'),
            ),
            OutlinedButton.icon(
              onPressed: wrongIds.isEmpty ? null : () => context.push('/mcq/session/$sessionId/review?wrong=1'),
              icon: const Icon(Icons.close),
              label: const Text('Review wrong'),
            ),
            FilledButton.icon(
              onPressed: wrongIds.isEmpty || bank == null ? null : () => _practiseMistakes(context, ref, bank, wrongIds),
              icon: const Icon(Icons.replay),
              label: const Text('Practise my mistakes'),
            ),
          ]),
        ],
      ),
    );
  }

  Future<void> _practiseMistakes(BuildContext context, WidgetRef ref, Bank bank, List<String> ids) async {
    final picked = [
      for (final id in ids)
        if (bank.questionById(id) case final q?) Picked(q, q.sectionId),
    ];
    if (picked.isEmpty) return;
    await startSession(context, ref,
        mode: SessionMode.practice, bankId: bank.meta.id, title: 'My mistakes — ${bank.meta.title}', picked: picked);
  }
}

class _SectionBar extends StatelessWidget {
  const _SectionBar({required this.title, required this.score});

  final String title;
  final SectionScore score;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: Text(title)),
            Text('${score.correct} / ${score.total}'),
          ]),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: score.total == 0 ? 0 : score.correct / score.total,
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
            color: score.percent >= 50 ? scheme.correct : scheme.wrong,
          ),
        ],
      ),
    );
  }
}

/// Every question from a finished session, as it was shown, with the
/// learner's answer, the correct answer and the explanation.
class ReviewScreen extends ConsumerWidget {
  const ReviewScreen({super.key, required this.sessionId, this.wrongOnly = false});

  final String sessionId;
  final bool wrongOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(_sessionViewProvider(sessionId)).value;
    if (view == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final bank = ref.watch(bankByIdProvider(view.session.bankId)).value;
    final root = ref.watch(imageRootProvider).value ?? '';
    final folder = bankFolderPath(root, bank, view.session.bankId);
    final indexes = [
      for (var i = 0; i < view.items.length; i++)
        if (!wrongOnly || view.items[i].isCorrect != true) i,
    ];
    return Scaffold(
      appBar: AppBar(title: Text(wrongOnly ? 'Wrong answers' : 'Review')),
      body: indexes.isEmpty
          ? const Center(child: Text('Nothing to review — all correct!'))
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: indexes.length,
              separatorBuilder: (_, _) => const Divider(height: 32),
              itemBuilder: (context, n) {
                final i = indexes[n];
                final s = view.snapshots[i];
                final item = view.items[i];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Question ${i + 1}', style: Theme.of(context).textTheme.labelLarge),
                    const SizedBox(height: 4),
                    Text(s.question, style: Theme.of(context).textTheme.titleMedium),
                    QuestionImage(path: s.image, bankFolderPath: folder),
                    for (var a = 0; a < s.answers.length; a++)
                      AnswerCard(
                        letter: String.fromCharCode(65 + a),
                        text: s.answers[a],
                        state: a == item.chosenIndex
                            ? (a == s.correctIndex ? AnswerState.correct : AnswerState.wrong)
                            : (a == s.correctIndex ? AnswerState.revealedCorrect : AnswerState.idle),
                      ),
                    if (item.chosenIndex == null)
                      Text('Not answered', style: TextStyle(color: Theme.of(context).colorScheme.wrong)),
                    ExplanationPanel(correct: item.isCorrect == true, explanation: s.explanation, reference: s.reference),
                  ],
                );
              },
            ),
    );
  }
}
