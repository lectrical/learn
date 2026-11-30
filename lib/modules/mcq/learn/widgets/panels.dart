import 'dart:math' as math;

import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/app_theme.dart';
import '../../../../core/layout.dart';
import '../../../../core/widgets/app_page.dart';

/// The practice-mode hint, once the learner asks for it.
class HintPanel extends StatelessWidget {
  const HintPanel({super.key, required this.hint});

  final String hint;

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: StatusBox(
        status: c.hint,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(FLucideIcons.lightbulb, color: c.hint),
            const SizedBox(width: 10),
            Expanded(child: Text(keepUnitsTogether(hint))),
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
    final c = context.colours;
    final type = context.theme.typography.body;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: StatusBox(
        status: correct ? c.correct : c.wrong,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(correct ? FLucideIcons.circleCheck : FLucideIcons.circleX, color: correct ? c.correct : c.wrong),
              const SizedBox(width: 8),
              Text(correct ? 'Well done' : 'Not quite', style: type.lg.copyWith(fontWeight: FontWeight.w600, color: c.text)),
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
                Icon(FLucideIcons.bookOpen, size: 16, color: c.mutedText),
                const SizedBox(width: 6),
                Flexible(child: Text(reference!, style: type.sm.copyWith(color: c.mutedText))),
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
          SizedBox.expand(child: CustomPaint(painter: _RingPainter(value.clamp(0, 1).toDouble(), colour))),
          Text('${(value * 100).round()}%',
              style: context.theme.typography.body.xs.copyWith(fontWeight: FontWeight.w600, color: context.colours.text)),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value, this.colour);

  final double value;
  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 5.0;
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    final arc = rect.deflate(stroke / 2);
    canvas.drawArc(arc, 0, math.pi * 2, false, paint..color = colour.withValues(alpha: 0.2));
    if (value > 0) canvas.drawArc(arc, -math.pi / 2, math.pi * 2 * value, false, paint..color = colour);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value || old.colour != colour;
}

/// A thin bar showing a fraction (0–1).
class ProgressBar extends StatelessWidget {
  const ProgressBar({super.key, required this.value, required this.colour, this.height = 6});

  final double value;
  final Color colour;
  final double height;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: Container(
          height: height,
          color: colour.withValues(alpha: 0.2),
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: value.clamp(0, 1).toDouble(),
            heightFactor: 1,
            child: ColoredBox(color: colour),
          ),
        ),
      );
}

/// Markdown styles taken from our theme. The Markdown package can't read the
/// app's theme itself, so without this its text is dark even in dark mode.
MarkdownStyleSheet explanationStyle(BuildContext context) {
  final c = context.colours;
  final type = context.theme.typography.body;
  final body = type.md.copyWith(color: c.text, height: 1.45);
  return MarkdownStyleSheet(
    p: body,
    strong: body.copyWith(fontWeight: FontWeight.w700),
    em: body.copyWith(fontStyle: FontStyle.italic),
    listBullet: body,
    a: body.copyWith(color: c.primaryText, decoration: TextDecoration.underline),
    code: body.copyWith(fontFamily: 'Consolas', backgroundColor: c.selected),
    h1: type.xl.copyWith(fontWeight: FontWeight.w700, color: c.text),
    h2: type.lg.copyWith(fontWeight: FontWeight.w700, color: c.text),
    h3: type.md.copyWith(fontWeight: FontWeight.w700, color: c.text),
    blockquote: body.copyWith(color: c.mutedText),
    tableBody: body,
    tableHead: body.copyWith(fontWeight: FontWeight.w700),
  );
}
