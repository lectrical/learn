import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/layout.dart';
import '../../../../core/app_theme.dart';

/// The practice-mode hint, once the learner asks for it.
class HintPanel extends StatelessWidget {
  const HintPanel({super.key, required this.hint});

  final String hint;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      color: context.colours.tint(context.colours.hint),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.lightbulb_outline, color: scheme.onTertiaryContainer),
            const SizedBox(width: 10),
            Expanded(child: Text(keepUnitsTogether(hint), style: TextStyle(color: scheme.onTertiaryContainer))),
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
    final accent = correct ? context.colours.correct : context.colours.wrong;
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
              MarkdownBody(
                data: keepUnitsTogether(explanation!),
                // Take colours from our theme, so the text is readable in dark mode.
                styleSheet: explanationStyle(context),
              ),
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

/// Markdown styles taken from our theme. The Markdown package can't read the
/// app's theme itself, so without this its text is dark even in dark mode.
MarkdownStyleSheet explanationStyle(BuildContext context) {
  final theme = Theme.of(context);
  final body = (theme.textTheme.bodyMedium ?? const TextStyle()).copyWith(color: theme.colorScheme.onSurface, height: 1.45);
  return MarkdownStyleSheet(
    p: body,
    strong: body.copyWith(fontWeight: FontWeight.w700),
    em: body.copyWith(fontStyle: FontStyle.italic),
    listBullet: body,
    a: body.copyWith(color: theme.colorScheme.primary, decoration: TextDecoration.underline),
    code: body.copyWith(fontFamily: 'Consolas', backgroundColor: theme.colorScheme.surfaceContainerHighest),
    h1: theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.onSurface),
    h2: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.onSurface),
    h3: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.onSurface),
    blockquote: body.copyWith(color: theme.colorScheme.onSurfaceVariant),
    tableBody: body,
    tableHead: body.copyWith(fontWeight: FontWeight.w700),
  );
}
