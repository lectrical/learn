import 'package:bank_format/bank_format.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/layout.dart';
import '../../../core/settings.dart';
import '../../../core/widgets/app_page.dart';
import '../data/answer_log.dart';
import '../data/bank_store.dart';
import '../data/session_repository.dart';
import 'mcq_providers.dart';
import 'widgets/answer_ring.dart';

/// The multiple-choice home: a paused session to resume, the banks, and the
/// way to Progress and Settings.
class McqHomeScreen extends ConsumerWidget {
  const McqHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final banksAsync = ref.watch(banksProvider);
    final hidden = ref.watch(settingsProvider).hiddenBankIds;
    final banks = [for (final b in banksAsync.value ?? const <Bank>[]) if (!hidden.contains(b.meta.id)) b];

    return AppPage(
      title: 'Multiple choice',
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(openSessionProvider);
          ref.invalidate(bankLoadProvider);
        },
        child: ListView(
          padding: pagePadding(context, top: 8),
          children: [
            for (final mode in SessionMode.values) _ContinueCard(mode: mode),
            const SectionHeading('Question banks'),
            if (banksAsync.isLoading) const Center(child: Padding(padding: EdgeInsets.all(24), child: FCircularProgress())),
            if (!banksAsync.isLoading && banks.isEmpty)
              Text('No question banks yet. Use Update banks in Settings.', style: TextStyle(color: context.colours.mutedText)),
            for (final b in banks) _BankCard(bank: b),
            const SizedBox(height: 16),
            FTileGroup(
              children: [
                FTile(
                  prefix: const Icon(FLucideIcons.chartLine),
                  title: const Text('Progress'),
                  suffix: const Icon(FLucideIcons.chevronRight),
                  onPress: () => context.push('/mcq/progress'),
                ),
                FTile(
                  prefix: const Icon(FLucideIcons.settings),
                  title: const Text('Settings'),
                  suffix: const Icon(FLucideIcons.chevronRight),
                  onPress: () => context.push('/mcq/settings'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A paused session: its ring, where it is up to, and its title.
class _ContinueCard extends ConsumerWidget {
  const _ContinueCard({required this.mode});

  final SessionMode mode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(openSessionProvider(mode)).value;
    if (view == null) return const SizedBox.shrink();
    final c = context.colours;
    final type = context.theme.typography.body;
    final what = mode == SessionMode.practice ? 'practice' : 'mock test';
    return AppCard(
      onPress: () => context.push('/mcq/session/${view.session.id}'),
      child: Row(children: [
        AnswerRing(
          tally: AnswerTally.ofItems(view.items),
          showNumber: false,
          // A mock test doesn't say how it is going until the end.
          marked: mode == SessionMode.practice,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Resume $what · Question ${view.session.currentIndex + 1} of ${view.items.length}',
                style: type.md.copyWith(fontWeight: FontWeight.w600, color: c.text)),
            Text(view.session.title, style: type.sm.copyWith(color: c.mutedText)),
          ]),
        ),
        Icon(FLucideIcons.chevronRight, color: c.mutedText),
      ]),
    );
  }
}

/// A bank: its title, how its questions have gone, and a ring for them.
class _BankCard extends ConsumerWidget {
  const _BankCard({required this.bank});

  final Bank bank;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ids = {for (final q in bank.allQuestions) q.id};
    final tally = ref.watch(answerLogProvider(bank.meta.id)).value?.tally(ids) ??
        AnswerTally(right: 0, wrong: 0, notTried: ids.length);
    final c = context.colours;
    final type = context.theme.typography.body;
    final words = tally.tried ? tally.words() : 'Not started · ${ids.length == 1 ? '1 question' : '${ids.length} questions'}';
    return AppCard(
      onPress: () => context.push('/mcq/bank/${bank.meta.id}'),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(bank.meta.title, style: type.lg.copyWith(fontWeight: FontWeight.w600, color: c.text)),
            const SizedBox(height: 2),
            Text(words, style: type.sm.copyWith(color: c.mutedText)),
          ]),
        ),
        const SizedBox(width: 12),
        AnswerRing(tally: tally, size: 56),
      ]),
    );
  }
}
