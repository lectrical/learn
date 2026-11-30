import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/app_theme.dart';

/// How an answer looks:
/// - [idle]: not answered yet.
/// - [selected]: chosen in a mock test (no right or wrong shown).
/// - [correct]: the learner chose it, and it's right.
/// - [wrong]: the learner chose it, and it's wrong.
/// - [revealedCorrect]: the right answer, shown after a wrong choice.
enum AnswerState { idle, selected, correct, wrong, revealedCorrect }

/// One answer to tap. Right and wrong always show an icon and a label as well
/// as colour, so the meaning never depends on colour alone.
class AnswerCard extends StatelessWidget {
  const AnswerCard({super.key, required this.letter, required this.text, required this.state, this.onTap});

  final String letter;
  final String text;
  final AnswerState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    final (Color bg, Color accent, IconData? icon, String? label) = switch (state) {
      AnswerState.idle => (c.card, c.border, null, null),
      AnswerState.selected => (c.selected, c.primary, FLucideIcons.circleDot, 'Selected'),
      AnswerState.correct => (c.tint(c.correct), c.correct, FLucideIcons.circleCheck, 'Correct'),
      AnswerState.revealedCorrect => (c.tint(c.correct), c.correct, FLucideIcons.circleCheck, 'Correct answer'),
      AnswerState.wrong => (c.tint(c.wrong), c.wrong, FLucideIcons.circleX, 'Your answer'),
    };
    final idle = state == AnswerState.idle;
    final type = context.theme.typography.body;
    final box = AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      constraints: const BoxConstraints(minHeight: 56),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent, width: idle ? 1 : 2),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: idle ? c.selected : accent,
            ),
            child: Text(
              letter,
              style: type.sm.copyWith(
                fontWeight: FontWeight.w700,
                color: idle ? c.text : (state == AnswerState.selected ? c.onPrimary : c.onStatus),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(child: Text(text, style: type.md.copyWith(color: c.text))),
          if (icon != null) ...[
            const SizedBox(width: 8),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: accent),
                Text(label!, style: type.xs.copyWith(color: c.text, fontWeight: FontWeight.w600)),
              ],
            ),
          ],
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: onTap == null ? box : FTappable(onPress: onTap, child: box),
    );
  }
}
