import 'package:bank_format/bank_format.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/palette.dart';
import '../../../core/widgets/area_box.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/dialogs.dart';
import 'author_controller.dart';

/// The "Section shares" part of bank settings: each top-level section's share of the exam, which
/// practice follows. Every change saves at once.
class SharesSettings extends ConsumerWidget {
  const SharesSettings({super.key, required this.bank});

  final Bank bank;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colours;
    final type = context.theme.typography.body;
    final shared = bank.sections.where((s) => s.share != null);
    final total = shared.fold(0, (sum, s) => sum + s.share!);
    final allShared = shared.length == bank.sections.length;
    final summary = shared.isEmpty
        ? 'No section has a share: practice counts every question the same.'
        : !allShared
        ? 'Some sections have no share: practice ignores the shares until every section has one.'
        : total == 100
        ? 'The shares add up to 100%: practice follows them.'
        : 'The shares add up to $total%: they must add up to 100%.';
    final fine = shared.isEmpty || (allShared && total == 100);
    return AreaBox(
      area: Area.coral,
      title: 'Section shares',
      children: [
        Text(
          "Each top-level section's share of the exam, as a percentage. Changes here save straight away.",
          style: type.sm.copyWith(color: c.mutedText),
        ),
        const SizedBox(height: 12),
        for (final s in bank.sections)
          Row(
            children: [
              Expanded(
                child: Text(s.title, style: type.md.copyWith(color: c.text)),
              ),
              Text(s.share == null ? 'No share' : '${s.share}%', style: type.sm.copyWith(color: c.mutedText)),
              ActionsMenu(
                key: Key('share-menu-${s.id}'),
                label: '${s.title} share',
                actions: [('Set share', () => _setShare(context, ref, s))],
              ),
            ],
          ),
        const SizedBox(height: 8),
        Text(summary, style: type.sm.copyWith(color: fine ? c.mutedText : c.wrongText)),
      ],
    );
  }

  Future<void> _setShare(BuildContext context, WidgetRef ref, SectionDef section) async {
    final text = await textDialog(
      context,
      title: 'Share for ${section.title}',
      body: 'A whole number from 1 to 100. Leave it empty for no share.',
      hint: 'Percentage',
      initial: section.share?.toString() ?? '',
      confirm: 'OK',
    );
    if (text == null || !context.mounted) return;
    final share = int.tryParse(text.replaceAll('%', ''));
    if (text.isNotEmpty && (share == null || share < 1 || share > 100)) {
      showToast(context, 'A share is a whole number from 1 to 100');
      return;
    }
    await ref
        .read(authorControllerProvider.notifier)
        .apply((e) => e.setSectionShare(bank.folder, section.id, text.isEmpty ? null : share));
  }
}
