import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/layout.dart';
import '../../../core/widgets/app_page.dart';
import '../data/session_repository.dart';

/// Every finished mock test with its answers, newest first.
final _mockAttemptsProvider = StreamProvider.autoDispose<List<SessionView>>((ref) {
  final repo = ref.watch(sessionRepositoryProvider);
  return repo.watchFinished().asyncMap((sessions) async => [
        for (final s in sessions)
          if (s.mode == SessionMode.mock.name) await repo.load(s.id),
      ]);
});

/// Past mock tests: when, how long, the score and pass or fail. Tapping one
/// opens its results, where its answers can be reviewed.
class MockHistoryScreen extends ConsumerWidget {
  const MockHistoryScreen({super.key, this.bankId});

  /// Only this bank's tests, when given (as Progress links to it).
  final String? bankId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attempts = ref.watch(_mockAttemptsProvider);
    final c = context.colours;
    final list = attempts.value?.where((v) => bankId == null || v.session.bankId == bankId).toList();
    return AppPage(
      title: 'Mock test history',
      body: list == null
          ? const Center(child: FCircularProgress())
          : list.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'No mock tests yet. Sit one from a bank to see it here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: c.mutedText),
                    ),
                  ),
                )
              : ListView(
                  padding: pagePadding(context, top: 8),
                  children: [for (final v in list) _AttemptCard(view: v)],
                ),
    );
  }
}

class _AttemptCard extends StatelessWidget {
  const _AttemptCard({required this.view});

  final SessionView view;

  @override
  Widget build(BuildContext context) {
    final s = view.session;
    final c = context.colours;
    final type = context.theme.typography.body;
    final right = view.items.where((i) => i.isCorrect == true).length;
    final unanswered = view.items.where((i) => i.chosenIndex == null).length;
    final wrong = view.items.length - right - unanswered;
    final passed = s.passed;
    return AppCard(
      onPress: () => context.push('/mcq/session/${s.id}/results'),
      child: DefaultTextStyle.merge(
        style: type.sm.copyWith(color: c.mutedText),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: Text(s.title, style: type.md.copyWith(fontWeight: FontWeight.w600, color: c.text))),
                if (passed != null) ...[
                  const SizedBox(width: 8),
                  _PassFail(passed: passed),
                ],
              ]),
              const SizedBox(height: 4),
              Row(children: [
                Expanded(child: Text('${_when(s.finishedAt)} · ${_took(Duration(milliseconds: s.elapsedMs))}')),
                Text('${s.scorePercent?.toStringAsFixed(1) ?? '–'}%',
                    style: type.md.copyWith(fontWeight: FontWeight.w600, color: c.text)),
              ]),
              const SizedBox(height: 2),
              Text('$right right · $wrong wrong · $unanswered not answered'),
            ]),
          ),
          const SizedBox(width: 8),
          Icon(FLucideIcons.chevronRight, color: c.mutedText),
        ]),
      ),
    );
  }

  /// "01/12/2026 19:42" in local time.
  static String _when(DateTime? d) {
    if (d == null) return '';
    final l = d.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(l.day)}/${two(l.month)}/${l.year} ${two(l.hour)}:${two(l.minute)}';
  }

  /// "1 h 12 min", "3 min" or "45 s".
  static String _took(Duration d) {
    if (d.inMinutes == 0) return '${d.inSeconds} s';
    if (d.inHours == 0) return '${d.inMinutes} min';
    return '${d.inHours} h ${d.inMinutes.remainder(60)} min';
  }
}

/// Pass or Fail with an icon and a label, never colour alone.
class _PassFail extends StatelessWidget {
  const _PassFail({required this.passed});

  final bool passed;

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    return StatusBox(
      status: passed ? c.correct : c.wrong,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(passed ? FLucideIcons.circleCheck : FLucideIcons.circleX, size: 14, color: passed ? c.correct : c.wrong),
        const SizedBox(width: 4),
        Text(passed ? 'Pass' : 'Fail', style: context.theme.typography.body.xs.copyWith(fontWeight: FontWeight.w600)),
      ]),
    );
  }
}
