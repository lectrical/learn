import 'dart:async';

import 'package:bank_format/bank_format.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/clock.dart';
import '../../../core/layout.dart';
import '../../../core/settings.dart';
import '../../../core/app_theme.dart';
import '../data/progress_db.dart';
import '../data/session_repository.dart';
import '../engine/snapshot.dart';
import 'mcq_providers.dart';
import 'widgets/answer_card.dart';
import 'widgets/panels.dart';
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
  final _hintsOpen = <String>{};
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
      _bookmarks = (await _repo.history(view.session.bankId)).bookmarked;
      _index = view.session.currentIndex.clamp(0, view.items.length - 1);
      _pages = PageController(initialPage: _index);
      _shownAt = _now();
      if (view.session.limitSeconds != null) {
        _ticker = Timer.periodic(const Duration(seconds: 1), (_) => unawaited(_tick()));
      }
      if (!mounted) return;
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

  Future<void> _showHint(SessionItem item) async {
    await _repo.useHint(item.id);
    _hintsOpen.add(item.id);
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
    final target = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      builder: (_) => QuestionGrid(items: view.items, current: _index),
    );
    if (target != null) _pages?.jumpToPage(target);
  }

  /// Asks before submitting a mock test, saying what is left.
  Future<void> _confirmSubmit() async {
    final items = _view!.items;
    final unanswered = items.where((i) => i.chosenIndex == null).length;
    final flagged = items.where((i) => i.flagged).length;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Submit test?'),
        content: Text('$unanswered unanswered, $flagged flagged.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep going')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Submit')),
        ],
      ),
    );
    if (ok == true) await _finish();
  }

  Future<void> _toggleBookmark(String questionId) async {
    final bankId = _view!.session.bankId;
    await _repo.toggleBookmark(bankId, questionId);
    setState(() {
      if (!_bookmarks.remove(questionId)) _bookmarks.add(questionId);
    });
  }

  Future<void> _report(QuestionSnapshot s) async {
    final controller = TextEditingController();
    final note = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Report a problem'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 4,
          decoration: const InputDecoration(hintText: "What's wrong with this question?"),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('Send')),
        ],
      ),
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
    if (view == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    // Text colour on the app bar, from the chosen theme.
    final barText = Theme.of(context).appBarTheme.foregroundColor ?? Theme.of(context).colorScheme.onPrimary;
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

    final scheme = Theme.of(context).colorScheme;
    final item = view.items[_index];
    final lowTime = remaining != null && remaining < const Duration(minutes: 5);

    return Scaffold(
      appBar: AppBar(
        title: Text('Question ${_index + 1} of $n'),
        actions: [
          if (!_isMock)
            IconButton(
              tooltip: _bookmarks.contains(snapshot.questionId) ? 'Remove bookmark' : 'Bookmark',
              icon: Icon(_bookmarks.contains(snapshot.questionId) ? Icons.star : Icons.star_border),
              onPressed: () => _toggleBookmark(snapshot.questionId),
            ),
          IconButton(tooltip: 'Pause', icon: const Icon(Icons.pause), onPressed: _pause),
          if (_isMock)
            Tooltip(
              message: 'Submit test',
              child: TextButton(
                onPressed: _confirmSubmit,
                style: TextButton.styleFrom(foregroundColor: barText),
                child: const Text('Submit'),
              ),
            )
          else
            PopupMenuButton<String>(
              onSelected: (_) => _report(snapshot),
              itemBuilder: (_) => const [PopupMenuItem(value: 'report', child: Text('Report a problem'))],
            ),
        ],
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(remaining == null ? 4 : 30),
          child: Column(
            children: [
              if (remaining != null)
                Container(
                  height: 26,
                  color: lowTime ? context.colours.wrong : Colors.black.withValues(alpha: 0.15),
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.timer_outlined, size: 16, color: lowTime ? context.colours.onStatus : barText),
                      const SizedBox(width: 6),
                      Text(
                        '${formatDuration(remaining)} left',
                        style: TextStyle(color: lowTime ? context.colours.onStatus : barText, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              LinearProgressIndicator(
                value: (_index + 1) / n,
                color: barText,
                backgroundColor: barText.withValues(alpha: 0.2),
              ),
            ],
          ),
        ),
      ),
      body: PageView.builder(
        controller: _pages,
        itemCount: n,
        onPageChanged: _onPageChanged,
        itemBuilder: (context, i) => _QuestionPage(
          snapshot: view.snapshots[i],
          item: view.items[i],
          mock: _isMock,
          hintOpen: _hintsOpen.contains(view.items[i].id) || view.items[i].hintUsed,
          bankFolder: bankFolderPath(_imageRoot, _bank, view.session.bankId),
          onAnswer: (choice) => _answer(i, choice),
          onHint: () => _showHint(view.items[i]),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: MaxWidth(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _index == 0 ? null : () => _goTo(_index - 1),
                    child: const Text('Previous'),
                  ),
                ),
                if (_isMock) ...[
                  IconButton(
                    tooltip: item.flagged ? 'Unflag' : 'Flag',
                    icon: Icon(
                      item.flagged ? Icons.flag : Icons.outlined_flag,
                      color: item.flagged ? scheme.error : null,
                    ),
                    onPressed: () => _toggleFlag(item),
                  ),
                  IconButton(tooltip: 'All questions', icon: const Icon(Icons.grid_view), onPressed: _openGrid),
                ] else
                  const SizedBox(width: 12),
                Expanded(
                  child: isLast
                      ? FilledButton(
                          onPressed: _isMock ? _confirmSubmit : _finish,
                          child: Text(_isMock ? 'Submit' : 'Finish'),
                        )
                      : FilledButton(onPressed: () => _goTo(_index + 1), child: const Text('Next')),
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
    required this.hintOpen,
    required this.bankFolder,
    required this.onAnswer,
    required this.onHint,
  });

  final QuestionSnapshot snapshot;
  final SessionItem item;
  final bool mock;
  final bool hintOpen;
  final String bankFolder;
  final ValueChanged<int> onAnswer;
  final VoidCallback onHint;

  @override
  Widget build(BuildContext context) {
    final answered = item.chosenIndex != null;
    final showResult = !mock && answered;
    return ListView(
      padding: pagePadding(context, top: 20),
      children: [
        Text(keepUnitsTogether(snapshot.question), style: Theme.of(context).textTheme.titleLarge),
        QuestionImage(path: snapshot.image, bankFolderPath: bankFolder),
        const SizedBox(height: 12),
        for (var i = 0; i < snapshot.answers.length; i++)
          AnswerCard(
            letter: String.fromCharCode(65 + i),
            text: keepUnitsTogether(snapshot.answers[i]),
            state: _stateFor(i),
            onTap: showResult ? null : () => onAnswer(i),
          ),
        if (!mock && !answered && snapshot.hint != null)
          hintOpen
              ? HintPanel(hint: snapshot.hint!)
              : Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: onHint,
                    icon: const Icon(Icons.lightbulb_outline),
                    label: const Text('Hint'),
                  ),
                ),
        if (showResult)
          ExplanationPanel(
            correct: item.isCorrect == true,
            explanation: snapshot.explanation,
            reference: snapshot.reference,
          ),
      ],
    );
  }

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
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.pause_circle_filled, size: 72, color: Theme.of(context).colorScheme.primary),
                const SizedBox(height: 12),
                Text('Paused', style: text.headlineMedium),
                const SizedBox(height: 4),
                Text(title, style: text.titleMedium),
                const SizedBox(height: 16),
                Text(progress),
                Text('Time used: ${formatDuration(used)}'),
                if (remaining != null) Text('Time left: ${formatDuration(remaining!)}'),
                const SizedBox(height: 4),
                const Text('The timer is stopped while paused.'),
                const SizedBox(height: 24),
                FilledButton.icon(onPressed: onResume, icon: const Icon(Icons.play_arrow), label: const Text('Resume')),
                const SizedBox(height: 8),
                TextButton(onPressed: onLeave, child: const Text('Leave and resume later')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
