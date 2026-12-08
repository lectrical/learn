import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reference_books/reference_books.dart';

import '../../../core/app_theme.dart';
import '../../../core/widgets/app_page.dart';
import 'regs_source.dart';

/// The checked text of every regulation, table or definition [reference] names, to write a
/// question from. Shown in the Author area only; the text never goes into a bank.
class RegulationPanel extends ConsumerWidget {
  const RegulationPanel({super.key, required this.reference});

  final String reference;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (reference.trim().isEmpty) return const SizedBox.shrink();
    final c = context.colours;
    final type = context.theme.typography.body;
    final muted = type.sm.copyWith(color: c.mutedText);
    final targets = ref.watch(regsTargetsProvider);
    return switch (targets) {
      AsyncData(value: null) => Text(
        'To see the checked regulations here, choose their folder in Settings → Publishing.',
        style: muted,
      ),
      AsyncData(:final value?) => _text(context, value),
      AsyncError() => Text("Couldn't read the checked regulations folder.", style: muted),
      _ => const SizedBox.shrink(),
    };
  }

  Widget _text(BuildContext context, List<Target> all) {
    final c = context.colours;
    final type = context.theme.typography.body;
    final covered = readReference(reference);
    final named = all.where((t) => covers(covered, t)).toList();
    if (named.isEmpty) {
      return Text('No checked text for this reference.', style: type.sm.copyWith(color: c.mutedText));
    }
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final t in named) ...[
            Text(
              t.kind == TargetKind.definition || t.title.isEmpty ? t.id : '${t.id} ${t.title}',
              style: type.sm.copyWith(fontWeight: FontWeight.w600, color: c.text),
            ),
            for (final line in t.text) Text(line, style: type.sm.copyWith(color: c.text)),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}
