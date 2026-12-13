import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/layout.dart';
import '../../../core/widgets/app_page.dart';
import 'mcq_providers.dart';
import 'practice_setup_screen.dart';
import 'widgets/panels.dart';

/// One bank: its sections with accuracy, and buttons to practise or sit a mock.
class BankScreen extends ConsumerWidget {
  const BankScreen({super.key, required this.bankId});

  final String bankId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bank = ref.watch(bankByIdProvider(bankId)).value;
    if (bank == null) return const LoadingPage();
    final stats = ref.watch(bankStatsProvider(bankId)).value;
    final c = context.colours;
    final type = context.theme.typography.body;

    return AppPage(
      title: bank.meta.title,
      body: ListView(
        padding: pagePadding(context, top: 12),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              Expanded(
                child: FButton(
                  onPress: () => openPractice(context, bankId),
                  prefix: const Icon(FLucideIcons.graduationCap),
                  child: const ButtonLabel('Practise'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FButton(
                  variant: .secondary,
                  onPress: () => context.push('/mcq/bank/$bankId/mock'),
                  prefix: const Icon(FLucideIcons.timer),
                  child: const ButtonLabel('Mock test'),
                ),
              ),
            ]),
          ),
          if (bank.guide.isNotEmpty)
            AppCard(
              margin: const EdgeInsets.symmetric(vertical: 4),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              onPress: () => context.push('/mcq/bank/$bankId/guide'),
              semanticsLabel: 'How the book is laid out',
              child: Row(children: [
                Icon(FLucideIcons.map, color: c.primaryText),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('How the book is laid out', style: type.md.copyWith(fontWeight: FontWeight.w600, color: c.text)),
                    const SizedBox(height: 2),
                    Text('Where to look, and the places that get mixed up', style: type.sm.copyWith(color: c.mutedText)),
                  ]),
                ),
                Icon(FLucideIcons.chevronRight, color: c.mutedText),
              ]),
            ),
          for (final (s, depth) in sectionsWithDepth(bank))
            Builder(builder: (context) {
              final stat = stats?.sections.where((x) => x.sectionId == s.id).firstOrNull;
              final count = bank.sectionAndDescendants(s.id).fold<int>(0, (n, id) => n + (bank.questionsBySection[id]?.length ?? 0));
              final tried = stat != null && stat.answered > 0;
              return AppCard(
                margin: EdgeInsets.fromLTRB(depth * 20.0, 4, 0, 4),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                onPress: count == 0 ? null : () => openPractice(context, bankId, section: s.id),
                semanticsLabel: s.title,
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(s.title, style: type.md.copyWith(fontWeight: FontWeight.w600, color: c.text)),
                      const SizedBox(height: 2),
                      Text('$count questions${tried ? ' · ${stat.percent.round()}% correct' : ''}',
                          style: type.sm.copyWith(color: c.mutedText)),
                      if (tried)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: ProgressBar(value: stat.percent / 100, colour: stat.percent >= 60 ? c.correct : c.wrong),
                        ),
                    ]),
                  ),
                  const SizedBox(width: 12),
                  Icon(FLucideIcons.play, color: count == 0 ? c.disabled : c.primaryText),
                ]),
              );
            }),
        ],
      ),
    );
  }
}
