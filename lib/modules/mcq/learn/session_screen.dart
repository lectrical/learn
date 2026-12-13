import 'dart:async';

import 'package:bank_format/bank_format.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/clock.dart';
import '../../../core/layout.dart';
import '../../../core/settings.dart';
import '../../../core/app_theme.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/dialogs.dart';
import '../data/answer_log.dart';
import '../data/progress_db.dart';
import '../data/session_repository.dart';
import '../engine/place_choices.dart';
import '../engine/snapshot.dart';
import 'mcq_providers.dart';
import 'widgets/answer_card.dart';
import 'widgets/key_words_step.dart';
import 'widgets/answer_ring.dart';
import 'widgets/panels.dart';
import 'widgets/place_step.dart';
import 'widgets/question_grid.dart';
import 'widgets/question_image.dart';

/// Taking a practice session or mock test, one question at a time.
class SessionScreen extends ConsumerStatefulWidget {
  const SessionScreen({super.key, required this.sessionId});

  final String sessionId;

  @override
  ConsumerState<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends ConsumerState<SessionScreen> {
  SessionView? _view;
  Bank? _bank;
  String _imageRoot = '';
  Set<String> _bookmarks = {};
  PageController? _pages;
  int _index = 0;
  DateTime _shownAt = DateTime.now();
  Timer? _ticker;
  bool _finishing = false;

  late final SessionRepository _repo = ref.read(sessionRepositoryProvider);
  late final SettingsRepository _settings = ref.read(settingsProvider);
  late final DateTime Function() _now = ref.read(clockProvider);
  late final AppLifecycleListener _lifecycle;
  bool get _isMock => _view?.mode == SessionMode.mock;

  @override
  void initState() {
    super.initState();
    // While this screen is open it owns pause and resume: going to the
    // background pauses the session, and coming back shows the Paused screen
    // from the database (never stale state).
    _lifecycle = AppLifecycleListener(onHide: _onHidden, onShow: _load);
    _load(first: true);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _ticker?.cancel();
    _pages?.dispose();
    // Leaving the screen (e.g. the back arrow) must not leave the timer running.
    if (_view?.session.status == 'active' && !_finishing) unawaited(_repo.pause(widget.sessionId));
    super.dispose();
  }

  Future<void> _onHidden() async {
    if (_view?.session.status != 'active') return;
    await _repo.pause(widget.sessionId);
    await _load();
  }

  Future<void> _load({bool first = false}) async {
    final view = await _repo.load(widget.sessionId);
    if (!mounted) return;
    if (view.isFinished) {
      context.go('/mcq/session/${widget.sessionId}/results');
      return;
    }
    if (first) {
      _bank = await ref.read(bankByIdProvider(view.session.bankId).future);
      _imageRoot = await ref.read(imageRootProvider.future);
      _bookmarks = await _repo.bookmarks(view.session.bankId);
      _index = view.session.currentIndex.clamp(0, view.items.length - 1);
      _pages = PageController(initialPage: _index);
      _shownAt = _now();
      if (view.session.limitSeconds != null) {
        _ticker = Timer.periodic(const Duration(seconds: 1), (_) => unawaited(_tick()));
      }
      if (!mounted) return;
    }
    // While paused the question pages are off screen. When they come back
    // they must open at the current question, not where the screen first
    // opened (the old position would show question 1 under "Question 3").
    final unpaused = _view?.session.status == 'paused' && view.session.status != 'paused';
    if (unpaused) {
      _pages?.dispose();
      _pages = PageController(initialPage: _index);
    }
    setState(() => _view = view);
  }

  Future<void> _tick() async {
    final view = _view;
    if (view == null || !mounted || view.session.status != 'active') return;
    final now = _now();
    unawaited(_settings.setLastSeenAt(now));
    if (view.clock.expired(now)) {
      // Check the stored clock before ending the test: the session may have
      // been paused while this screen wasn't looking.
      final fresh = await _repo.load(widget.sessionId);
      if (!mounted) return;
      if (fresh.session.status == 'active' && fresh.clock.expired(_now())) {
        await _finish(timeUp: true);
      } else {
        setState(() => _view = fresh);
      }
    } else {
      setState(() {});
    }
  }

  Future<void> _answer(int itemIndex, int choice) async {
    final view = _view!;
    final item = view.items[itemIndex];
    if (!_isMock && item.chosenIndex != null) return;
    if (ref.read(settingsProvider).haptics) unawaited(HapticFeedback.selectionClick());
    await _repo.answer(item.id, choice, timeMs: _now().difference(_shownAt).inMilliseconds);
    await _load();
  }

  Future<void> _checkKeys(SessionItem item) async {
    await _repo.checkKeys(item.id);
    await _load();
  }

  Future<void> _pickChapter(SessionItem item, String id) async {
    await _repo.pickChapter(item.id, id);
    await _load();
  }

  Future<void> _pickSection(SessionItem item, String id) async {
    await _repo.pickSection(item.id, id);
    await _load();
  }

  Future<void> _showHint(SessionItem item) async {
    await _repo.useHintStep(item.id);
    await _load();
  }

  void _goTo(int index) {
    _pages?.animateToPage(index, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
  }

  void _onPageChanged(int index) {
    setState(() => _index = index);
    _shownAt = _now();
    _repo.setCurrentIndex(widget.sessionId, index);
  }

  Future<void> _pause() async {
    await _repo.pause(widget.sessionId);
    await _load();
  }

  Future<void> _resume() async {
    await _repo.resume(widget.sessionId);
    _shownAt = _now();
    await _load();
  }

  Future<void> _finish({bool timeUp = false}) async {
    if (_finishing) return;
    _finishing = true;
    _ticker?.cancel();
    await _repo.finish(widget.sessionId);
    if (!mounted) return;
    context.go('/mcq/session/${widget.sessionId}/results${timeUp ? '?timeup=1' : ''}');
  }

  Future<void> _toggleFlag(SessionItem item) async {
    await _repo.setFlag(item.id, !item.flagged);
    await _load();
  }

  Future<void> _openGrid() async {
    final view = _view!;
    final target = await showFSheet<int>(
      context: context,
      side: .btt,
      mainAxisMaxRatio: 0.8,
      builder: (_) => QuestionGrid(items: view.items, current: _index),
    );
    if (target != null) _pages?.jumpToPage(target);
  }

  /// Asks before submitting a mock test, saying what is left.
  Future<void> _confirmSubmit() async {
    final items = _view!.items;
    final unanswered = items.where((i) => i.chosenIndex == null).length;
    final flagged = items.where((i) => i.flagged).length;
    final ok = await confirmDialog(
      context,
      title: 'Submit test?',
      body: '$unanswered unanswered, $flagged flagged.',
      cancel: 'Keep going',
      confirm: 'Submit',
    );
    if (ok) await _finish();
  }

  Future<void> _toggleBookmark(String questionId) async {
    final bankId = _view!.session.bankId;
    await _repo.toggleBookmark(bankId, questionId);
    setState(() {
      if (!_bookmarks.remove(questionId)) _bookmarks.add(questionId);
    });
  }

  Future<void> _report(QuestionSnapshot s) async {
    final note = await textDialog(
      context,
      title: 'Report a problem',
      hint: "What's wrong with this question?",
      confirm: 'Send',
      maxLines: 4,
    );
    if (note == null || note.isEmpty) return;
    final title = _bank?.meta.title ?? s.bankId;
    await _repo.addReport(bankId: s.bankId, questionId: s.questionId, note: note);
    await SharePlus.instance.share(
      ShareParams(
        subject: 'Lectrical Learn report: ${s.questionId}',
        text: 'Lectrical Learn report\nBank: $title (${s.bankId})\nQuestion: ${s.questionId}\n${s.question}\n\n$note',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final view = _view;
    if (view == null) return const LoadingPage();
    final now = _now();

    if (view.session.status == 'paused') {
      return PausedView(
        title: view.session.title,
        used: view.clock.elapsed(now),
        remaining: view.clock.remaining(now),
        progress: '${view.items.where((i) => i.chosenIndex != null).length} of ${view.items.length} answered',
        onResume: _resume,
        onLeave: () => context.go('/mcq'),
      );
    }

    final n = view.items.length;
    final snapshot = view.snapshots[_index];
    final remaining = view.clock.remaining(now);
    final isLast = _index == n - 1;
    final c = context.colours;
    final type = context.theme.typography.body;
    final item = view.items[_index];
    final lowTime = remaining != null && remaining < const Duration(minutes: 5);
    final bookmarked = _bookmarks.contains(snapshot.questionId);

    return AppPage(
      title: '${_index + 1} of $n',
      // How it's going so far. A mock test shows only how many are answered.
      titleLeading: AnswerRing(tally: AnswerTally.ofItems(view.items), size: 26, showNumber: false, marked: !_isMock),
      actions: [
        if (!_isMock)
          FHeaderAction(
            icon: Icon(bookmarked ? FLucideIcons.bookmarkCheck : FLucideIcons.bookmark, color: bookmarked ? c.flag : null),
            semanticsLabel: bookmarked ? 'Remove bookmark' : 'Bookmark',
            onPress: () => _toggleBookmark(snapshot.questionId),
          ),
        FHeaderAction(icon: const Icon(FLucideIcons.pause), semanticsLabel: 'Pause', onPress: _pause),
        if (_isMock)
          FButton(
            variant: .ghost,
            size: .sm,
            mainAxisSize: MainAxisSize.min,
            semanticsLabel: 'Submit test',
            onPress: _confirmSubmit,
            child: const Text('Submit'),
          )
        else
          FHeaderAction(
            icon: const Icon(FLucideIcons.messageSquareWarning),
            semanticsLabel: 'Report a problem',
            onPress: () => _report(snapshot),
          ),
      ],
      body: Column(
        children: [
          if (remaining != null)
            Container(
              key: const Key('timer-strip'),
              height: 28,
              color: lowTime ? c.tint(c.flag) : c.selected,
              alignment: Alignment.center,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(FLucideIcons.timer, size: 16, color: lowTime ? c.flag : c.text),
                  const SizedBox(width: 6),
                  Text(
                    '${formatDuration(remaining)} left',
                    style: type.sm.copyWith(color: c.text, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          Expanded(
            child: PageView.builder(
              controller: _pages,
              itemCount: n,
              onPageChanged: _onPageChanged,
              itemBuilder: (context, i) => _QuestionPage(
                snapshot: view.snapshots[i],
                item: view.items[i],
                mock: _isMock,
                hintLadder: hintLadder(_bank, view.snapshots[i]),
                bankFolder: bankFolderPath(_imageRoot, _bank, view.session.bankId),
                onAnswer: (choice) => _answer(i, choice),
                onHint: () => _showHint(view.items[i]),
                placeLabel: (id) => _bank == null ? placeName(id) : placeLabel(_bank!, id),
                onCheckKeys: () => _checkKeys(view.items[i]),
                onPickChapter: (id) => _pickChapter(view.items[i], id),
                onPickSection: (id) => _pickSection(view.items[i], id),
              ),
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
                    onPress: _index == 0 ? null : () => _goTo(_index - 1),
                    child: const ButtonLabel('Previous'),
                  ),
                ),
                if (_isMock) ...[
                  const SizedBox(width: 8),
                  FButton.icon(
                    variant: item.flagged ? .secondary : .ghost,
                    selected: item.flagged,
                    semanticsLabel: item.flagged ? 'Unflag' : 'Flag',
                    onPress: () => _toggleFlag(item),
                    child: Icon(FLucideIcons.flag, color: item.flagged ? c.flag : null),
                  ),
                  FButton.icon(
                    variant: .ghost,
                    semanticsLabel: 'All questions',
                    onPress: _openGrid,
                    child: const Icon(FLucideIcons.layoutGrid),
                  ),
                  const SizedBox(width: 8),
                ] else
                  const SizedBox(width: 12),
                Expanded(
                  child: isLast
                      ? FButton(
                          onPress: _isMock ? _confirmSubmit : _finish,
                          child: ButtonLabel(_isMock ? 'Submit' : 'Finish'),
                        )
                      : FButton(onPress: () => _goTo(_index + 1), child: const ButtonLabel('Next')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuestionPage extends StatelessWidget {
  const _QuestionPage({
    required this.snapshot,
    required this.item,
    required this.mock,
    required this.hintLadder,
    required this.bankFolder,
    required this.onAnswer,
    required this.onHint,
    required this.placeLabel,
    required this.onCheckKeys,
    required this.onPickChapter,
    required this.onPickSection,
  });

  final QuestionSnapshot snapshot;
  final SessionItem item;
  final bool mock;
  final List<String> hintLadder;
  final String bankFolder;
  final ValueChanged<int> onAnswer;
  final VoidCallback onHint;
  final String Function(String id) placeLabel;
  final VoidCallback onCheckKeys;
  final ValueChanged<String> onPickChapter;
  final ValueChanged<String> onPickSection;

  @override
  Widget build(BuildContext context) {
    final answered = item.chosenIndex != null;
    final showResult = !mock && answered;
    // Where to look, before the answers: key words, then chapter, then section.
    final chapter = mock ? null : snapshot.chapterStep;
    final section = mock ? null : snapshot.sectionStep;
    final keys = chapter == null ? const <String>[] : snapshot.find?.keys ?? const <String>[];
    final keysDone = keys.isEmpty || item.keysChecked;
    final chapterDone = chapter == null || item.chapterChoice != null;
    final sectionDone = section == null || item.sectionChoice != null;
    final showAnswers = answered || (keysDone && chapterDone && sectionDone);
    return ListView(
      padding: pagePadding(context, top: 20),
      children: [
        if (keys.isNotEmpty)
          KeyWordsStep(itemId: item.id, question: snapshot.question, keys: keys, checked: item.keysChecked, onCheck: onCheckKeys)
        else
          Text(keepUnitsTogether(snapshot.question),
              style: context.theme.typography.body.xl.copyWith(fontWeight: FontWeight.w600, color: context.colours.text)),
        QuestionImage(path: snapshot.image, bankFolderPath: bankFolder),
        if (chapter != null && keysDone)
          PlaceChoiceStep(
              // Part 7's sections stand in as chapters.
              heading: chapter.choices.any((id) => placeFromId(id)?.part == '7') ? 'Which chapter or section?' : 'Which chapter?',
              step: chapter, picked: item.chapterChoice, label: placeLabel, onPick: onPickChapter),
        if (section != null && keysDone && chapterDone)
          PlaceChoiceStep(heading: 'Which section?', step: section, picked: item.sectionChoice, label: placeLabel, onPick: onPickSection),
        const SizedBox(height: 12),
        if (showAnswers)
          for (var i = 0; i < snapshot.answers.length; i++)
            AnswerCard(
              letter: String.fromCharCode(65 + i),
              text: keepUnitsTogether(snapshot.answers[i]),
              state: _stateFor(i),
              onTap: showResult ? null : () => onAnswer(i),
            ),
        if (!mock && !answered && showAnswers && hintLadder.isNotEmpty) ...[
          // A hint used before steps were counted showed all of it.
          if (_hintShown > 0) HintPanel(steps: hintLadder.take(_hintShown).toList()),
          if (_hintShown < hintLadder.length)
            Align(
              alignment: Alignment.centerLeft,
              child: FButton(
                variant: .ghost,
                mainAxisSize: MainAxisSize.min,
                onPress: onHint,
                prefix: const Icon(FLucideIcons.lightbulb),
                child: Text(hintLadder.length > 1 ? 'Where to look' : 'Hint'),
              ),
            ),
        ],
        if (showResult)
          ExplanationPanel(
            correct: item.isCorrect == true,
            explanation: snapshot.explanation,
            reference: snapshot.reference,
            further: snapshot.further,
            place: snapshot.place,
            find: snapshot.find,
          ),
      ],
    );
  }

  int get _hintShown => item.hintSteps == 0 && item.hintUsed ? hintLadder.length : item.hintSteps;

  AnswerState _stateFor(int i) {
    final chosen = item.chosenIndex;
    if (chosen == null) return AnswerState.idle;
    if (mock) return i == chosen ? AnswerState.selected : AnswerState.idle;
    if (i == chosen) return i == snapshot.correctIndex ? AnswerState.correct : AnswerState.wrong;
    if (i == snapshot.correctIndex) return AnswerState.revealedCorrect;
    return AnswerState.idle;
  }
}

/// Shown while a session is paused: the timer is stopped.
class PausedView extends StatelessWidget {
  const PausedView({
    super.key,
    required this.title,
    required this.used,
    required this.remaining,
    required this.progress,
    required this.onResume,
    required this.onLeave,
  });

  final String title;
  final Duration used;
  final Duration? remaining;
  final String progress;
  final VoidCallback onResume;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    final type = context.theme.typography.body;
    return FScaffold(
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: DefaultTextStyle.merge(
              style: type.md.copyWith(color: c.text),
              textAlign: TextAlign.center,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(FLucideIcons.circlePause, size: 72, color: c.primaryText),
                  const SizedBox(height: 12),
                  Text('Paused', style: type.xl2.copyWith(fontWeight: FontWeight.w700, color: c.text)),
                  const SizedBox(height: 4),
                  Text(title, style: type.lg.copyWith(color: c.text)),
                  const SizedBox(height: 16),
                  Text(progress),
                  Text('Time used: ${formatDuration(used)}'),
                  if (remaining != null) Text('Time left: ${formatDuration(remaining!)}'),
                  const SizedBox(height: 4),
                  Text('The timer is stopped while paused.', style: TextStyle(color: c.mutedText)),
                  const SizedBox(height: 24),
                  FButton(
                    mainAxisSize: MainAxisSize.min,
                    onPress: onResume,
                    prefix: const Icon(FLucideIcons.play),
                    child: const ButtonLabel('Resume'),
                  ),
                  const SizedBox(height: 8),
                  FButton(
                    variant: .ghost,
                    mainAxisSize: MainAxisSize.min,
                    onPress: onLeave,
                    child: const ButtonLabel('Leave and resume later'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
