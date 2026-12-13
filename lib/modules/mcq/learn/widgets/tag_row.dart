import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/app_theme.dart';
import '../../data/answer_log.dart';
import 'answer_ring.dart';

/// One choice on the Practise tab: ring, name, how many questions, box.
///
/// A row with smaller ones inside it has two parts to tap: the row opens it
/// and the box ticks all of it. Any other row is ticked by tapping anywhere.
class TagRow extends StatelessWidget {
  const TagRow({
    super.key,
    required this.title,
    required this.count,
    required this.on,
    required this.onTick,
    this.tally,
    this.note,
    this.partlyOn = false,
    this.inside = false,
    this.open,
    this.onOpen,
  });

  final String title;

  /// How many questions choosing this gives.
  final int count;

  /// Fully ticked.
  final bool on;

  /// Some of the smaller ones are ticked.
  final bool partlyOn;

  /// Null when it can't be ticked.
  final VoidCallback? onTick;

  /// How the questions this row gives have gone, or null for no ring.
  final AnswerTally? tally;

  /// A line under the name, e.g. "1 of 3 chosen".
  final String? note;

  /// A smaller row inside another.
  final bool inside;

  /// Whether it is open, or null when there is nothing inside it.
  final bool? open;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    final type = context.theme.typography.body;
    final open = this.open;
    final words = [title, count == 1 ? '1 question' : '$count questions', ?tally?.spoken, ?note].join(', ');

    final name = Padding(
      padding: EdgeInsets.fromLTRB(inside ? 40 : 14, 6, 4, 6),
      child: Row(
        children: [
          if (tally != null) ...[AnswerRing(tally: tally!), const SizedBox(width: 12)],
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: type.md.copyWith(color: count == 0 ? c.mutedText : c.text)),
                if (note != null) Text(note!, style: type.sm.copyWith(color: c.primaryText)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text('$count', style: type.sm.copyWith(color: c.mutedText)),
          if (open != null) ...[
            const SizedBox(width: 6),
            Icon(open ? FLucideIcons.chevronDown : FLucideIcons.chevronRight, size: 18, color: c.mutedText),
          ],
        ],
      ),
    );
    final box = SizedBox(
      width: 48,
      height: 48,
      child: Center(
        child: _Box(on: on, partlyOn: partlyOn, enabled: onTick != null),
      ),
    );

    final Widget row;
    if (open == null) {
      row = FTappable(
        behavior: HitTestBehavior.opaque,
        onPress: onTick,
        semanticsLabel: words,
        semanticsChecked: on,
        excludeSemantics: true,
        child: Row(
          children: [
            Expanded(child: name),
            box,
          ],
        ),
      );
    } else {
      row = Row(
        children: [
          Expanded(
            child: FTappable(
              behavior: HitTestBehavior.opaque,
              onPress: onOpen,
              semanticsLabel: words,
              semanticsExpanded: open,
              excludeSemantics: true,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52),
                child: Center(child: name),
              ),
            ),
          ),
          FTappable(
            behavior: HitTestBehavior.opaque,
            onPress: onTick,
            semanticsLabel: 'All of $title',
            semanticsChecked: on,
            excludeSemantics: true,
            child: box,
          ),
        ],
      );
    }
    return ColoredBox(
      color: inside ? c.background : c.card,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: inside ? 48 : 52),
        child: row,
      ),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({required this.on, required this.partlyOn, required this.enabled});

  final bool on;
  final bool partlyOn;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    final filled = on || partlyOn;
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        color: filled ? c.primary : null,
        borderRadius: corners,
        border: Border.all(
          color: filled
              ? c.primary
              : enabled
              ? c.mutedText
              : c.disabled,
          width: 1.5,
        ),
      ),
      child: filled ? Icon(on ? FLucideIcons.check : FLucideIcons.minus, size: 14, color: c.onPrimary) : null,
    );
  }
}
