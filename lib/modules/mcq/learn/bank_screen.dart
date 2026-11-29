import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme.dart';
import 'mcq_providers.dart';
import 'practice_setup_screen.dart';

/// One bank: its sections with accuracy, and buttons to practise or sit a mock.
class BankScreen extends ConsumerWidget {
  const BankScreen({super.key, required this.bankId});

  final String bankId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bank = ref.watch(bankByIdProvider(bankId)).value;
    if (bank == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final stats = ref.watch(bankStatsProvider(bankId)).value;
    final colour = bankColour(bank.meta.colour);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(bank.meta.title), backgroundColor: colour, foregroundColor: onColour(colour)),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => openPractice(context, bankId),
                  icon: const Icon(Icons.school),
                  label: const Text('Practice'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () => context.push('/mcq/bank/$bankId/mock'),
                  icon: const Icon(Icons.timer),
                  label: const Text('Mock test'),
                ),
              ),
            ]),
          ),
          for (final (s, depth) in sectionsWithDepth(bank))
            Builder(builder: (context) {
              final stat = stats?.sections.where((x) => x.sectionId == s.id).firstOrNull;
              final count = bank.sectionAndDescendants(s.id).fold<int>(0, (n, id) => n + (bank.questionsBySection[id]?.length ?? 0));
              return Card(
                margin: EdgeInsets.fromLTRB(16.0 + depth * 16, 4, 16, 4),
                child: ListTile(
                  title: Text(s.title),
                  subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('$count questions${stat != null && stat.answered > 0 ? ' · ${stat.percent.round()}% correct' : ''}'),
                    if (stat != null && stat.answered > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: LinearProgressIndicator(
                          value: stat.percent / 100,
                          color: stat.percent >= 60 ? scheme.correct : scheme.wrong,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                  ]),
                  trailing: const Icon(Icons.play_arrow),
                  onTap: count == 0 ? null : () => openPractice(context, bankId, section: s.id),
                ),
              );
            }),
        ],
      ),
    );
  }
}
