import 'package:bank_format/bank_format.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/layout.dart';
import '../../../core/app_theme.dart';
import '../../../core/widgets/app_page.dart';
import '../data/session_repository.dart';
import '../engine/scoring.dart';
import '../engine/selection.dart';
import 'mcq_providers.dart';
import 'start_session.dart';
import 'widgets/answer_card.dart';
import 'widgets/panels.dart';
import 'widgets/question_feedback.dart';
import 'widgets/question_image.dart';

final _sessionViewProvider = FutureProvider.autoDispose.family<SessionView, String>(
  (ref, id) => ref.watch(sessionRepositoryProvider).load(id),
);

List<ScoreItem> _itemsOf(SessionView v) =>
    [for (final i in v.items) (isCorrect: i.isCorrect, sectionId: i.sectionId, hintUsed: i.hintUsed)];

Score _scoreOf(SessionView v) => score(_itemsOf(v), passMarkPercent: v.session.passMarkPercent);

/// The score and breakdown after a session.
class ResultsScreen extends ConsumerWidget {
  const ResultsScreen({super.key, required this.sessionId, this.timeUp = false});

  final String sessionId;
  final bool timeUp;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewAsync = ref.watch(_sessionViewProvider(sessionId));
    final view = viewAsync.value;
    if (view == null) return const LoadingPage();
    final bank = ref.watch(bankByIdProvider(view.session.bankId)).value;
    final s = _scoreOf(view);
    final c = context.colours;
    final type = context.theme.typography.body;
    final passed = s.passed;
    final wrongIds = [
      for (var i = 0; i < view.items.length; i++)
        if (view.items[i].isCorrect != true) view.snapshots[i].questionId,
    ];

    return AppPage(
      title: view.session.title,
      onClose: () => context.go('/mcq'),
      body: ListView(
        padding: pagePadding(context),
        children: [
          if (timeUp)
            StatusBox(
              status: c.wrong,
              child: Row(children: [
                Icon(FLucideIcons.timerOff, color: c.wrong),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text("Time's up", style: type.md.copyWith(fontWeight: FontWeight.w600)),
                    const Text('The test was submitted automatically.'),
                  ]),
                ),
              ]),
            ),
          const SizedBox(height: 8),
          Center(
            child: Text('${s.correct} / ${s.total} (${s.percent.toStringAsFixed(1)}%)',
                style: type.xl3.copyWith(fontWeight: FontWeight.w600, color: c.text)),
          ),
          const SizedBox(height: 8),
          if (passed != null)
            Center(
              child: StatusBox(
                status: passed ? c.correct : c.wrong,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(passed ? FLucideIcons.circleCheck : FLucideIcons.circleX, size: 18, color: passed ? c.correct : c.wrong),
                  const SizedBox(width: 6),
                  Text(passed ? 'Pass' : 'Fail', style: type.md.copyWith(fontWeight: FontWeight.w600)),
                ]),
              ),
            ),
          if (passed != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Center(child: Text('Pass mark ${view.session.passMarkPercent}%', style: type.sm.copyWith(color: c.mutedText))),
            ),
          const SizedBox(height: 12),
          Center(
            child: DefaultTextStyle.merge(
              style: type.sm.copyWith(color: c.text),
              child: Wrap(spacing: 16, children: [
                Text('Time taken: ${formatDuration(view.clock.elapsed(view.session.finishedAt ?? DateTime.now()))}'),
                if (view.mode == SessionMode.practice) Text('Hints used: ${s.hintsUsed}'),
              ]),
            ),
          ),
          const SizedBox(height: 20),
          QuestionFeedback(
            groups: questionFeedback(_itemsOf(view)),
            titleOf: (id) => bank?.sectionById(id ?? '')?.title ?? (id == null ? 'Other' : '(deleted section)'),
            onTap: (n) => context.push('/mcq/session/$sessionId/review?q=${n - 1}'),
          ),
          const SizedBox(height: 24),
          Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
            FButton(
              variant: .outline,
              mainAxisSize: MainAxisSize.min,
              onPress: () => context.push('/mcq/session/$sessionId/review'),
              prefix: const Icon(FLucideIcons.list),
              child: const ButtonLabel('Review all'),
            ),
            FButton(
              variant: .outline,
              mainAxisSize: MainAxisSize.min,
              onPress: wrongIds.isEmpty ? null : () => context.push('/mcq/session/$sessionId/review?wrong=1'),
              prefix: const Icon(FLucideIcons.x),
              child: const ButtonLabel('Review wrong'),
            ),
            FButton(
              mainAxisSize: MainAxisSize.min,
              onPress: wrongIds.isEmpty || bank == null ? null : () => _practiseMistakes(context, ref, bank, wrongIds),
              prefix: const Icon(FLucideIcons.rotateCcw),
              child: const ButtonLabel('Practise my mistakes'),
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

/// Every question from a finished session, as it was shown, with the
/// learner's answer, the correct answer and the explanation.
class ReviewScreen extends ConsumerWidget {
  const ReviewScreen({super.key, required this.sessionId, this.wrongOnly = false, this.only});

  final String sessionId;
  final bool wrongOnly;

  /// Show just this question (0-based position), from the feedback chips.
  final int? only;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(_sessionViewProvider(sessionId)).value;
    if (view == null) return const LoadingPage();
    final bank = ref.watch(bankByIdProvider(view.session.bankId)).value;
    final root = ref.watch(imageRootProvider).value ?? '';
    final folder = bankFolderPath(root, bank, view.session.bankId);
    final indexes = [
      for (var i = 0; i < view.items.length; i++)
        if ((only == null || only == i) && (!wrongOnly || view.items[i].isCorrect != true)) i,
    ];
    final c = context.colours;
    final type = context.theme.typography.body;
    return AppPage(
      title: wrongOnly ? 'Wrong answers' : 'Review',
      body: indexes.isEmpty
          ? Center(child: Text('Nothing to review — all correct!', style: TextStyle(color: c.text)))
          : ListView.separated(
              padding: pagePadding(context),
              itemCount: indexes.length,
              separatorBuilder: (_, _) => const FDivider(),
              itemBuilder: (context, n) {
                final i = indexes[n];
                final s = view.snapshots[i];
                final item = view.items[i];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Question ${i + 1}', style: type.sm.copyWith(fontWeight: FontWeight.w600, color: c.mutedText)),
                    const SizedBox(height: 4),
                    Text(keepUnitsTogether(s.question), style: type.lg.copyWith(fontWeight: FontWeight.w600, color: c.text)),
                    QuestionImage(path: s.image, bankFolderPath: folder),
                    for (var a = 0; a < s.answers.length; a++)
                      AnswerCard(
                        letter: String.fromCharCode(65 + a),
                        text: keepUnitsTogether(s.answers[a]),
                        state: a == item.chosenIndex
                            ? (a == s.correctIndex ? AnswerState.correct : AnswerState.wrong)
                            : (a == s.correctIndex ? AnswerState.revealedCorrect : AnswerState.idle),
                      ),
                    if (item.chosenIndex == null)
                      Text('Not answered', style: TextStyle(color: c.wrongText)),
                    ExplanationPanel(correct: item.isCorrect == true, explanation: s.explanation, reference: s.reference),
                  ],
                );
              },
            ),
    );
  }
}
