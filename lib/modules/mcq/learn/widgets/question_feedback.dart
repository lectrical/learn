import 'package:forui/forui.dart';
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
    final c = context.colours;
    final label = context.theme.typography.body.sm.copyWith(fontWeight: FontWeight.w600, color: c.text);
    return LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth >= 600;
      return FCard(
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              color: c.selected,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: wide
                  ? Row(children: [
                      SizedBox(width: 200, child: Text('Section', style: label)),
                      const SizedBox(width: 16),
                      Expanded(child: Text('Question feedback', style: label)),
                      SizedBox(width: 64, child: Text('Score', style: label, textAlign: TextAlign.end)),
                    ])
                  : Text('Question feedback', style: label),
            ),
            for (final (i, g) in groups.indexed) ...[
              if (i > 0) Container(height: 1, color: c.border),
              Padding(
                padding: const EdgeInsets.all(12),
                child: wide ? _wideRow(context, g) : _narrowRow(context, g),
              ),
            ],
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

  Widget _wideRow(BuildContext context, FeedbackGroup g) {
    final style = context.theme.typography.body.sm.copyWith(color: context.colours.text);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 200, child: Text(titleOf(g.sectionId), style: style)),
        const SizedBox(width: 16),
        Expanded(child: _chips(g)),
        SizedBox(width: 64, child: Text(formatPercent(g.score.percent), style: style, textAlign: TextAlign.end)),
      ],
    );
  }

  Widget _narrowRow(BuildContext context, FeedbackGroup g) {
    final style = context.theme.typography.body.sm.copyWith(color: context.colours.text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Text(titleOf(g.sectionId), style: style)),
          const SizedBox(width: 12),
          Text(formatPercent(g.score.percent), style: style.copyWith(fontWeight: FontWeight.w600)),
        ]),
        const SizedBox(height: 10),
        _chips(g),
      ],
    );
  }
}

/// "100%", "66.7%": one decimal place only when it isn't a whole number.
String formatPercent(double p) => p == p.roundToDouble() ? '${p.round()}%' : '${p.toStringAsFixed(1)}%';

class _MarkChip extends StatelessWidget {
  const _MarkChip({required this.mark, required this.onTap});

  final QuestionMark mark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    final style = context.theme.typography.body.sm.copyWith(color: c.text);
    final border = BorderSide(color: c.border);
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
      child: FTappable(
        key: Key('feedback-${mark.number}'),
        onPress: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: BorderRadius.circular(6),
            border: Border.fromBorderSide(border),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            cell(Text('${mark.number}', style: style)),
            cell(Text(mark.correct ? '1/1' : '0/1', style: style)),
            cell(
              Icon(mark.correct ? FLucideIcons.check : FLucideIcons.x, size: 18, color: mark.correct ? c.correct : c.wrong),
              last: true,
            ),
          ]),
        ),
      ),
    );
  }
}
