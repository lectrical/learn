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
    final scheme = Theme.of(context).colorScheme;
    final (Color bg, Color border, Color fg, IconData? icon, String? label) = switch (state) {
      AnswerState.idle => (scheme.surfaceContainerLow, scheme.outlineVariant, scheme.onSurface, null, null),
      AnswerState.selected => (scheme.primaryContainer, scheme.primary, scheme.onPrimaryContainer, Icons.radio_button_checked, 'Selected'),
      AnswerState.correct => (context.colours.tint(context.colours.correct), context.colours.correct, scheme.onSurface, Icons.check_circle, 'Correct'),
      AnswerState.revealedCorrect => (context.colours.tint(context.colours.correct), context.colours.correct, scheme.onSurface, Icons.check_circle, 'Correct answer'),
      AnswerState.wrong => (context.colours.tint(context.colours.wrong), context.colours.wrong, scheme.onSurface, Icons.cancel, 'Your answer'),
    };
    final accent = switch (state) {
      AnswerState.correct || AnswerState.revealedCorrect => context.colours.correct,
      AnswerState.wrong => context.colours.wrong,
      AnswerState.selected => scheme.primary,
      AnswerState.idle => scheme.onSurfaceVariant,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        constraints: const BoxConstraints(minHeight: 56),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: border, width: state == AnswerState.idle ? 1 : 2),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 15,
                    backgroundColor: accent,
                    foregroundColor: state == AnswerState.idle ? scheme.surface : Colors.white,
                    child: Text(letter, style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(child: Text(text, style: TextStyle(color: fg, fontSize: 16))),
                  if (icon != null) ...[
                    const SizedBox(width: 8),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(icon, color: accent),
                        Text(label!, style: TextStyle(color: accent, fontSize: 12, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
