import 'package:bank_format/bank_format.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/layout.dart';
import '../../../core/settings.dart';
import '../../../core/widgets/app_page.dart';
import '../data/bank_store.dart';
import '../data/session_repository.dart';
import 'mcq_providers.dart';
import 'practice_setup_screen.dart';
import 'widgets/panels.dart';

/// The multiple-choice home: paused sessions, quick actions and the banks.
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
            if (banks.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: FButton(
                    onPress: () => _withBank(context, banks, (b) => openPractice(context, b.meta.id)),
                    prefix: const Icon(FLucideIcons.graduationCap),
                    child: const ButtonLabel('Practice'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FButton(
                    variant: .secondary,
                    onPress: () => _withBank(context, banks, (b) => context.push('/mcq/bank/${b.meta.id}/mock')),
                    prefix: const Icon(FLucideIcons.timer),
                    child: const ButtonLabel('Mock test'),
                  ),
                ),
              ]),
              const SizedBox(height: 8),
              FButton(
                variant: .outline,
                onPress: () => _withBank(context, banks, (b) => openPractice(context, b.meta.id, filter: 'wrong')),
                prefix: const Icon(FLucideIcons.rotateCcw),
                child: const ButtonLabel('Review mistakes'),
              ),
            ],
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
                  prefix: const Icon(FLucideIcons.history),
                  title: const Text('History'),
                  subtitle: const Text('Past mock tests and their answers'),
                  suffix: const Icon(FLucideIcons.chevronRight),
                  onPress: () => context.push('/mcq/history'),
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

  /// Runs [action] with the only bank, or asks which bank when there are several.
  Future<void> _withBank(BuildContext context, List<Bank> banks, void Function(Bank) action) async {
    if (banks.length == 1) return action(banks.single);
    final chosen = await showFSheet<Bank>(
      context: context,
      side: .btt,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FTileGroup(
            label: const Text('Which bank?'),
            children: [
              for (final b in banks)
                FTile(
                  prefix: ColourDot(colour: bankColour(b.meta.colour)),
                  title: Text(b.meta.title),
                  onPress: () => Navigator.pop(context, b),
                ),
            ],
          ),
        ),
      ),
    );
    if (chosen != null) action(chosen);
  }
}

class _ContinueCard extends ConsumerWidget {
  const _ContinueCard({required this.mode});

  final SessionMode mode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(openSessionProvider(mode)).value;
    if (view == null) return const SizedBox.shrink();
    final answered = view.items.where((i) => i.chosenIndex != null).length;
    final c = context.colours;
    final type = context.theme.typography.body;
    final what = mode == SessionMode.practice ? 'practice' : 'mock test';
    return AppCard(
      onPress: () => context.push('/mcq/session/${view.session.id}'),
      child: Row(children: [
        Icon(FLucideIcons.circlePlay, size: 32, color: c.primaryText),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Resume $what — ${view.session.currentIndex + 1} of ${view.items.length}',
                style: type.md.copyWith(fontWeight: FontWeight.w600, color: c.text)),
            Text('${view.session.title} · $answered answered', style: type.sm.copyWith(color: c.mutedText)),
          ]),
        ),
        Icon(FLucideIcons.chevronRight, color: c.mutedText),
      ]),
    );
  }
}

class _BankCard extends ConsumerWidget {
  const _BankCard({required this.bank});

  final Bank bank;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(bankStatsProvider(bank.meta.id)).value;
    final colour = bankColour(bank.meta.colour);
    final c = context.colours;
    final type = context.theme.typography.body;
    return AppCard(
      padding: EdgeInsets.zero,
      onPress: () => context.push('/mcq/bank/${bank.meta.id}'),
      child: Container(
        decoration: BoxDecoration(border: Border(left: BorderSide(color: colour, width: 6))),
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(bank.meta.title, style: type.lg.copyWith(fontWeight: FontWeight.w600, color: c.text)),
              if (bank.meta.description != null)
                Text(bank.meta.description!, maxLines: 2, overflow: TextOverflow.ellipsis, style: type.sm.copyWith(color: c.text)),
              const SizedBox(height: 4),
              Text('${bank.allQuestions.length} questions · ${stats?.seen ?? 0} seen', style: type.xs.copyWith(color: c.mutedText)),
            ]),
          ),
          const SizedBox(width: 12),
          ProgressRing(value: stats?.coverage ?? 0, colour: colour),
        ]),
      ),
    );
  }
}
