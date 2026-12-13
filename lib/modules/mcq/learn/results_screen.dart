import 'package:bank_format/bank_format.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/layout.dart';
import '../../../core/app_theme.dart';
import '../../../core/widgets/app_page.dart';
import '../data/answer_log.dart';
import '../data/session_repository.dart';
import '../engine/scoring.dart';
import '../engine/selection.dart';
import 'mcq_providers.dart';
import 'start_session.dart';
import 'widgets/answer_card.dart';
import 'widgets/answer_ring.dart';
import 'widgets/panels.dart';
import 'widgets/question_feedback.dart';
import 'widgets/question_image.dart';

final _sessionViewProvider = FutureProvider.autoDispose.family<SessionView, String>(
  (ref, id) => ref.watch(sessionRepositoryProvider).load(id),
);

List<ScoreItem> _itemsOf(SessionView v) => [
  for (final i in v.items) (isCorrect: i.isCorrect, sectionId: i.sectionId, hintUsed: i.hintUsed),
];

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
              child: Row(
                children: [
                  Icon(FLucideIcons.timerOff, color: c.wrong),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Time's up", style: type.md.copyWith(fontWeight: FontWeight.w600)),
                        const Text('The test was submitted automatically.'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              '${s.correct} / ${s.total} (${s.percent.toStringAsFixed(1)}%)',
              style: type.xl3.copyWith(fontWeight: FontWeight.w600, color: c.text),
            ),
          ),
          const SizedBox(height: 8),
          if (passed != null)
            Center(
              child: StatusBox(
                status: passed ? c.correct : c.wrong,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      passed ? FLucideIcons.circleCheck : FLucideIcons.circleX,
                      size: 18,
                      color: passed ? c.correct : c.wrong,
                    ),
                    const SizedBox(width: 6),
                    Text(passed ? 'Pass' : 'Fail', style: type.md.copyWith(fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
          if (passed != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Center(
                child: Text('Pass mark ${view.session.passMarkPercent}%', style: type.sm.copyWith(color: c.mutedText)),
              ),
            ),
          const SizedBox(height: 12),
          Center(
            child: DefaultTextStyle.merge(
              style: type.sm.copyWith(color: c.text),
              child: Wrap(
                spacing: 16,
                children: [
                  Text('Time taken: ${formatDuration(view.clock.elapsed(view.session.finishedAt ?? DateTime.now()))}'),
                  if (view.mode == SessionMode.practice) Text('Hints used: ${s.hintsUsed}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          QuestionFeedback(
            groups: questionFeedback(_itemsOf(view)),
            titleOf: (id) => bank?.sectionById(id ?? '')?.title ?? (id == null ? 'Other' : '(deleted section)'),
            onTap: (n) => context.push('/mcq/session/$sessionId/review?q=${n - 1}'),
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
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
                onPress: wrongIds.isEmpty || bank == null
                    ? null
                    : () => _practiseMistakes(context, ref, bank, wrongIds),
                prefix: const Icon(FLucideIcons.rotateCcw),
                child: const ButtonLabel('Practise my mistakes'),
              ),
            ],
          ),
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
    await startSession(
      context,
      ref,
      mode: SessionMode.practice,
      bankId: bank.meta.id,
      title: 'My mistakes — ${bank.meta.title}',
      picked: picked,
    );
  }
}

/// The questions from a finished session, one at a time: the question as it
/// was shown, the learner's answer, the correct answer and the explanation.
/// Swipe or use Previous and Next; the grid jumps to any question.
class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({super.key, required this.sessionId, this.wrongOnly = false, this.start});

  final String sessionId;

  /// Only the questions answered wrongly (or not answered).
  final bool wrongOnly;

  /// The question to open at (0-based position in the session), e.g. from a
  /// chip on the results sheet.
  final int? start;

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  PageController? _pages;
  int _page = 0;

  @override
  void dispose() {
    _pages?.dispose();
    super.dispose();
  }

  void _goTo(int page) =>
      _pages?.animateToPage(page, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);

  void _done() => context.canPop() ? context.pop() : context.go('/mcq/session/${widget.sessionId}/results');

  Future<void> _openGrid(SessionView view, List<int> indexes) async {
    final target = await showFSheet<int>(
      context: context,
      side: .btt,
      mainAxisMaxRatio: 0.8,
      builder: (_) => _ReviewGrid(view: view, current: indexes[_page]),
    );
    if (target == null || !mounted) return;
    final page = indexes.indexOf(target);
    // A right answer isn't in the wrong-only list: open the full review there.
    if (page < 0) {
      context.pushReplacement('/mcq/session/${widget.sessionId}/review?q=$target');
    } else {
      _pages?.jumpToPage(page);
    }
  }

  @override
  Widget build(BuildContext context) {
    final view = ref.watch(_sessionViewProvider(widget.sessionId)).value;
    if (view == null) return const LoadingPage();
    final bank = ref.watch(bankByIdProvider(view.session.bankId)).value;
    final root = ref.watch(imageRootProvider).value ?? '';
    final folder = bankFolderPath(root, bank, view.session.bankId);
    final indexes = [
      for (var i = 0; i < view.items.length; i++)
        if (!widget.wrongOnly || view.items[i].isCorrect != true) i,
    ];
    final c = context.colours;
    if (indexes.isEmpty) {
      return AppPage(
        title: 'Wrong answers',
        body: Center(
          child: Text('Nothing to review — all correct!', style: TextStyle(color: c.text)),
        ),
      );
    }
    if (_pages == null) {
      _page = widget.start == null ? 0 : indexes.indexOf(widget.start!).clamp(0, indexes.length - 1);
      _pages = PageController(initialPage: _page);
    }
    final n = indexes.length;
    final isLast = _page == n - 1;
    final taken = formatDuration(view.clock.elapsed(view.session.finishedAt ?? DateTime.now()));
    final hints = view.mode == SessionMode.practice ? ' · Hints used: ${_scoreOf(view).hintsUsed}' : '';

    return AppPage(
      title: widget.wrongOnly ? 'Wrong answer ${_page + 1} of $n' : '${_page + 1} of $n',
      titleLeading: AnswerRing(tally: AnswerTally.ofItems(view.items), size: 26, showNumber: false),
      actions: [
        FHeaderAction(
          icon: const Icon(FLucideIcons.layoutGrid),
          semanticsLabel: 'All questions',
          onPress: () => _openGrid(view, indexes),
        ),
      ],
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Text(
              'Time taken: $taken$hints',
              textAlign: TextAlign.center,
              style: context.theme.typography.body.sm.copyWith(color: c.mutedText),
            ),
          ),
          Expanded(
            child: PageView.builder(
              controller: _pages,
              itemCount: n,
              onPageChanged: (page) => setState(() => _page = page),
              itemBuilder: (context, page) => _ReviewPage(view: view, index: indexes[page], bankFolder: folder),
            ),
          ),
        ],
      ),
      footer: SafeArea(
        top: false,
        child: MaxWidth(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: FButton(
                    variant: .outline,
                    onPress: _page == 0 ? null : () => _goTo(_page - 1),
                    child: const ButtonLabel('Previous'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: isLast
                      ? FButton(onPress: _done, child: const ButtonLabel('Done'))
                      : FButton(onPress: () => _goTo(_page + 1), child: const ButtonLabel('Next')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One reviewed question.
class _ReviewPage extends StatelessWidget {
  const _ReviewPage({required this.view, required this.index, required this.bankFolder});

  final SessionView view;
  final int index;
  final String bankFolder;

  @override
  Widget build(BuildContext context) {
    final s = view.snapshots[index];
    final item = view.items[index];
    final c = context.colours;
    final type = context.theme.typography.body;
    return ListView(
      padding: pagePadding(context, top: 20),
      children: [
        Text(
          'Question ${index + 1}',
          style: type.sm.copyWith(fontWeight: FontWeight.w600, color: c.mutedText),
        ),
        const SizedBox(height: 4),
        Text(
          keepUnitsTogether(s.question),
          style: type.xl.copyWith(fontWeight: FontWeight.w600, color: c.text),
        ),
        QuestionImage(path: s.image, bankFolderPath: bankFolder),
        const SizedBox(height: 12),
        for (var a = 0; a < s.answers.length; a++)
          AnswerCard(
            letter: String.fromCharCode(65 + a),
            text: keepUnitsTogether(s.answers[a]),
            state: a == item.chosenIndex
                ? (a == s.correctIndex ? AnswerState.correct : AnswerState.wrong)
                : (a == s.correctIndex ? AnswerState.revealedCorrect : AnswerState.idle),
          ),
        if (item.chosenIndex == null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text('Not answered', style: TextStyle(color: c.wrongText)),
          ),
        ExplanationPanel(
          correct: item.isCorrect == true,
          explanation: s.explanation,
          reference: s.reference,
          further: s.further,
          place: s.place,
          find: s.find,
        ),
      ],
    );
  }
}

/// Every question as a numbered tile marked right (✓), wrong (✗) or not
/// answered (–). Tapping one returns its position in the session.
class _ReviewGrid extends StatelessWidget {
  const _ReviewGrid({required this.view, required this.current});

  final SessionView view;
  final int current;

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    final type = context.theme.typography.body;
    final right = view.items.where((i) => i.isCorrect == true).length;
    final unanswered = view.items.where((i) => i.chosenIndex == null).length;
    return ColoredBox(
      color: c.card,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Questions',
                style: type.lg.copyWith(fontWeight: FontWeight.w600, color: c.text),
              ),
              Text(
                '$right right · ${view.items.length - right - unanswered} wrong · $unanswered not answered',
                style: type.sm.copyWith(color: c.mutedText),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (var i = 0; i < view.items.length; i++)
                        Builder(
                          builder: (context) {
                            final item = view.items[i];
                            final (status, mark, icon) = item.chosenIndex == null
                                ? (c.wrong, 'not answered', FLucideIcons.minus)
                                : item.isCorrect == true
                                ? (c.correct, 'right', FLucideIcons.check)
                                : (c.wrong, 'wrong', FLucideIcons.x);
                            return FTappable(
                              key: Key('review-grid-${i + 1}'),
                              semanticsLabel: 'Question ${i + 1}, $mark',
                              onPress: () => Navigator.pop(context, i),
                              // The label already says the number and the mark.
                              child: ExcludeSemantics(
                                child: Container(
                                  width: 52,
                                  height: 52,
                                  decoration: BoxDecoration(
                                    color: c.tint(status),
                                    borderRadius: corners,
                                    border: Border.all(
                                      color: i == current ? c.text : status,
                                      width: i == current ? 3 : 1.5,
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        '${i + 1}',
                                        style: TextStyle(color: c.text, fontWeight: FontWeight.bold),
                                      ),
                                      Icon(icon, size: 14, color: status),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
