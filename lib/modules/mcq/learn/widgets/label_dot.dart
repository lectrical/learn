import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/app_theme.dart';
import '../../tags/topic_label.dart';

/// A circle that fills up as the learner does better: empty (not enough
/// answers), a quarter, half, full. The fill says it without the colour.
class LabelDot extends StatelessWidget {
  const LabelDot({super.key, required this.label});

  final TopicLabel label;

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    final (colour, fill) = switch (label) {
      TopicLabel.notEnough => (c.mutedText, 0.0),
      TopicLabel.weak => (c.wrong, 0.25),
      TopicLabel.gettingThere => (c.flag, 0.5),
      TopicLabel.strong => (c.correct, 1.0),
    };
    return CustomPaint(size: const Size.square(14), painter: _DotPainter(colour, fill));
  }
}

class _DotPainter extends CustomPainter {
  _DotPainter(this.colour, this.fill);

  final Color colour;
  final double fill;

  @override
  void paint(Canvas canvas, Size size) {
    final circle = Offset.zero & size;
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, size.height * (1 - fill), size.width, size.height));
    canvas.drawOval(circle, Paint()..color = colour);
    canvas.restore();
    canvas.drawArc(
      circle.deflate(1),
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = colour
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_DotPainter old) => old.colour != colour || old.fill != fill;
}
