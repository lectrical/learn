import 'package:bank_format/bank_format.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/settings.dart';
import '../data/bank_store.dart';
import '../data/session_repository.dart';
import '../../../core/layout.dart';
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

    return Scaffold(
      appBar: AppBar(title: const Text('Multiple choice')),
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
                  child: FilledButton.icon(
                    onPressed: () => _withBank(context, banks, (b) => openPractice(context, b.meta.id)),
                    icon: const Icon(Icons.school),
                    label: const Text('Practice'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () => _withBank(context, banks, (b) => context.push('/mcq/bank/${b.meta.id}/mock')),
                    icon: const Icon(Icons.timer),
                    label: const Text('Mock test'),
                  ),
                ),
              ]),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => _withBank(context, banks, (b) => openPractice(context, b.meta.id, filter: 'wrong')),
                icon: const Icon(Icons.replay),
                label: const Text('Review mistakes'),
              ),
            ],
            const SectionHeading('Question banks'),
            if (banksAsync.isLoading) const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
            if (!banksAsync.isLoading && banks.isEmpty)
              const Text('No question banks yet. Use Update banks in Settings.'),
            for (final b in banks) _BankCard(bank: b),
            const SizedBox(height: 16),
            Card(
              child: Column(children: [
                ListTile(
                  leading: const Icon(Icons.insights),
                  title: const Text('Progress'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/mcq/progress'),
                ),
                const Divider(indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.settings),
                  title: const Text('Settings'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/mcq/settings'),
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  /// Runs [action] with the only bank, or asks which bank when there are several.
  Future<void> _withBank(BuildContext context, List<Bank> banks, void Function(Bank) action) async {
    if (banks.length == 1) return action(banks.single);
    final chosen = await showModalBottomSheet<Bank>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          for (final b in banks)
            ListTile(
              leading: CircleAvatar(backgroundColor: bankColour(b.meta.colour)),
              title: Text(b.meta.title),
              onTap: () => Navigator.pop(context, b),
            ),
        ]),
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
    final scheme = Theme.of(context).colorScheme;
    final what = mode == SessionMode.practice ? 'practice' : 'mock test';
    return Card(
      color: scheme.secondaryContainer,
      child: ListTile(
        leading: const Icon(Icons.play_circle_fill, size: 36),
        title: Text('Resume $what — ${view.session.currentIndex + 1} of ${view.items.length}'),
        subtitle: Text('${view.session.title} · $answered answered'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push('/mcq/session/${view.session.id}'),
      ),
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
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/mcq/bank/${bank.meta.id}'),
        child: Container(
          decoration: BoxDecoration(border: Border(left: BorderSide(color: colour, width: 6))),
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(bank.meta.title, style: Theme.of(context).textTheme.titleMedium),
                if (bank.meta.description != null) Text(bank.meta.description!, maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text('${bank.allQuestions.length} questions · ${stats?.seen ?? 0} seen',
                    style: Theme.of(context).textTheme.bodySmall),
              ]),
            ),
            const SizedBox(width: 12),
            ProgressRing(value: stats?.coverage ?? 0, colour: colour),
          ]),
        ),
      ),
    );
  }
}
