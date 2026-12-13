import 'package:bank_format/bank_format.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/app_theme.dart';
import '../../data/answer_log.dart';
import '../../engine/place_choices.dart';
import '../../tags/book_tags.dart';
import '../../tags/tag.dart';
import 'answer_ring.dart';

/// One place in the book on a list: ring, "Part 4" with its outline title
/// under it, and how many questions choosing it gives.
class PlaceRow extends StatelessWidget {
  const PlaceRow({
    super.key,
    required this.bank,
    required this.tag,
    required this.count,
    required this.tally,
    required this.onTap,
    this.chosen = false,
  });

  final Bank bank;
  final Tag tag;
  final int count;
  final AnswerTally tally;
  final VoidCallback? onTap;

  /// This is the place chosen now.
  final bool chosen;

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    final type = context.theme.typography.body;
    final id = placeIdOf(tag);
    final name = placeName(id);
    final title = bank.bookEntry(id)?.title;
    final countText = count == 1 ? '1 question' : '$count questions';
    return FTappable(
      behavior: HitTestBehavior.opaque,
      onPress: onTap,
      selected: chosen,
      semanticsLabel: [name, ?title, countText, tally.spoken].join(', '),
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              AnswerRing(tally: tally),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: type.md.copyWith(fontWeight: FontWeight.w600, color: c.text),
                    ),
                    if (title != null) Text(title, style: type.sm.copyWith(color: c.mutedText)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text('$count', style: type.sm.copyWith(color: c.mutedText)),
              const SizedBox(width: 6),
              Icon(
                chosen ? FLucideIcons.check : FLucideIcons.chevronRight,
                size: 18,
                color: chosen ? c.primaryText : c.mutedText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Rows on a card, with a line between each.
class RowCard extends StatelessWidget {
  const RowCard({super.key, required this.rows});

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: c.card, borderRadius: corners),
      foregroundDecoration: BoxDecoration(
        borderRadius: corners,
        border: Border.all(color: c.border),
      ),
      child: Column(
        children: [
          for (final (i, row) in rows.indexed) ...[if (i > 0) Container(height: 1, color: c.border), row],
        ],
      ),
    );
  }
}

/// A row on a [RowCard] that goes somewhere: "‹ All Parts", "All 3 tests ›".
class LinkRow extends StatelessWidget {
  const LinkRow({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    return FTappable(
      behavior: HitTestBehavior.opaque,
      onPress: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48, minWidth: double.infinity),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Text(
            label,
            style: context.theme.typography.body.sm.copyWith(fontWeight: FontWeight.w600, color: c.text),
          ),
        ),
      ),
    );
  }
}
