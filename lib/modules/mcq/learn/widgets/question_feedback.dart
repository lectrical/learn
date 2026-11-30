import 'package:material_ui/material_ui.dart';

import '../../../../core/app_theme.dart';
import '../../engine/scoring.dart';

/// "Question feedback" like an exam feedback sheet: one row per section, a
/// chip per question (number, mark, tick or cross) and the section's score.
/// A table on wide screens; on phones each section stacks.
class QuestionFeedback extends StatelessWidget {
  const QuestionFeedback({super.key, required this.groups, required this.titleOf, required this.onTap});

  final List<FeedbackGroup> groups;

  /// The section's name, from its id.
  final String Function(String? sectionId) titleOf;

  /// Called with the question's number (1-based).
  final void Function(int number) onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth >= 600;
      final rows = <Widget>[
        for (final (i, g) in groups.indexed) ...[
          if (i > 0) Divider(height: 1, color: scheme.outlineVariant),
          Padding(
            padding: const EdgeInsets.all(12),
            child: wide ? _wideRow(context, g) : _narrowRow(context, g),
          ),
        ],
      ];
      return Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              color: scheme.surfaceContainerHigh,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: wide
                  ? Row(children: [
                      SizedBox(width: 200, child: Text('Section', style: text.labelLarge)),
                      const SizedBox(width: 16),
                      Expanded(child: Text('Question feedback', style: text.labelLarge)),
                      SizedBox(width: 64, child: Text('Score', style: text.labelLarge, textAlign: TextAlign.end)),
                    ])
                  : Text('Question feedback', style: text.labelLarge),
            ),
            ...rows,
          ],
        ),
      );
    });
  }

  Widget _chips(FeedbackGroup g) => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [for (final q in g.questions) _MarkChip(mark: q, onTap: () => onTap(q.number))],
      );

  Widget _wideRow(BuildContext context, FeedbackGroup g) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 200, child: Text(titleOf(g.sectionId), style: Theme.of(context).textTheme.bodyMedium)),
          const SizedBox(width: 16),
          Expanded(child: _chips(g)),
          SizedBox(width: 64, child: Text(formatPercent(g.score.percent), textAlign: TextAlign.end)),
        ],
      );

  Widget _narrowRow(BuildContext context, FeedbackGroup g) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Text(titleOf(g.sectionId), style: Theme.of(context).textTheme.bodyMedium)),
            const SizedBox(width: 12),
            Text(formatPercent(g.score.percent)),
          ]),
          const SizedBox(height: 10),
          _chips(g),
        ],
      );
}

/// "100%", "66.7%": one decimal place only when it isn't a whole number.
String formatPercent(double p) => p == p.roundToDouble() ? '${p.round()}%' : '${p.toStringAsFixed(1)}%';

class _MarkChip extends StatelessWidget {
  const _MarkChip({required this.mark, required this.onTap});

  final QuestionMark mark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final border = BorderSide(color: scheme.outline);
    Widget cell(Widget child, {bool last = false}) => Container(
          constraints: const BoxConstraints(minWidth: 34),
          height: 32,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(border: last ? null : Border(right: border)),
          child: child,
        );
    return Semantics(
      button: true,
      label: 'Question ${mark.number}: ${mark.correct ? 'right' : 'wrong'}',
      excludeSemantics: true,
      child: Material(
        key: Key('feedback-${mark.number}'),
        color: scheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6), side: border),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            cell(Text('${mark.number}')),
            cell(Text(mark.correct ? '1/1' : '0/1')),
            cell(
              Icon(mark.correct ? Icons.check : Icons.close, size: 18, color: mark.correct ? context.colours.correct : context.colours.wrong),
              last: true,
            ),
          ]),
        ),
      ),
    );
  }
}
