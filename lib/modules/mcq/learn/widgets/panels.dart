import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme.dart';

/// The practice-mode hint, once the learner asks for it.
class HintPanel extends StatelessWidget {
  const HintPanel({super.key, required this.hint});

  final String hint;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      color: scheme.tertiaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.lightbulb_outline, color: scheme.onTertiaryContainer),
            const SizedBox(width: 10),
            Expanded(child: Text(hint, style: TextStyle(color: scheme.onTertiaryContainer))),
          ],
        ),
      ),
    );
  }
}

/// Right or wrong, then why: the explanation (Markdown) and the reference.
class ExplanationPanel extends StatelessWidget {
  const ExplanationPanel({super.key, required this.correct, this.explanation, this.reference});

  final bool correct;
  final String? explanation;
  final String? reference;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = correct ? scheme.correct : scheme.wrong;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: accent, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(correct ? Icons.check_circle : Icons.cancel, color: accent),
              const SizedBox(width: 8),
              Text(correct ? 'Well done' : 'Not quite',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(color: accent)),
            ]),
            if (explanation != null) ...[
              const SizedBox(height: 8),
              MarkdownBody(data: explanation!),
            ],
            if (reference != null) ...[
              const SizedBox(height: 8),
              Row(children: [
                Icon(Icons.menu_book_outlined, size: 16, color: scheme.onSurfaceVariant),
                const SizedBox(width: 6),
                Flexible(child: Text(reference!, style: TextStyle(color: scheme.onSurfaceVariant))),
              ]),
            ],
          ],
        ),
      ),
    );
  }
}

/// A ring showing a fraction (0–1) with its percentage in the middle.
class ProgressRing extends StatelessWidget {
  const ProgressRing({super.key, required this.value, required this.colour, this.size = 52});

  final double value;
  final Color colour;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.expand(
            child: CircularProgressIndicator(
              value: value.clamp(0, 1),
              strokeWidth: 5,
              color: colour,
              backgroundColor: colour.withValues(alpha: 0.2),
            ),
          ),
          Text('${(value * 100).round()}%', style: Theme.of(context).textTheme.labelMedium),
        ],
      ),
    );
  }
}
