import 'dart:math' as math;

import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/app_theme.dart';
import '../../data/answer_log.dart';

/// The one way the app shows how questions are going: green for right last
/// time, a thinner red for wrong last time, and the empty track for not tried.
/// The number in the middle is always % right, rounded down ("–" before
/// anything is tried).
///
/// In a mock test that isn't finished, [marked] is false: the ring fills in
/// the primary colour for answered questions and gives nothing away.
class AnswerRing extends StatelessWidget {
  const AnswerRing({super.key, required this.tally, this.size = 34, this.showNumber = true, this.marked = true});

  final AnswerTally tally;

  /// 34 on rows, 56 on cards, 96 on results, 26 in a page header.
  final double size;

  /// The % right in the middle. Never shown when not [marked].
  final bool showNumber;
  final bool marked;

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    final type = context.theme.typography.body;
    final number = !tally.tried ? '–' : '${tally.percentRight}${size >= 80 ? '%' : ''}';
    final style = size >= 80
        ? type.xl2.copyWith(fontWeight: FontWeight.w700)
        : size >= 50
        ? type.md.copyWith(fontWeight: FontWeight.w600)
        : type.xs.copyWith(fontWeight: FontWeight.w600);
    final answered = tally.right + tally.wrong;
    return Semantics(
      label: marked ? tally.spoken : '$answered of ${tally.total} answered',
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _RingPainter(
            tally: tally,
            marked: marked,
            track: c.border,
            right: c.correct,
            wrong: c.wrong,
            answered: c.primary,
          ),
          child: showNumber && marked
              ? Center(
                  child: Padding(
                    padding: EdgeInsets.all(size * 0.16),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(number, style: style.copyWith(color: c.text)),
                    ),
                  ),
                )
              : null,
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.tally,
    required this.marked,
    required this.track,
    required this.right,
    required this.wrong,
    required this.answered,
  });

  final AnswerTally tally;
  final bool marked;
  final Color track;
  final Color right;
  final Color wrong;
  final Color answered;

  @override
  void paint(Canvas canvas, Size size) {
    final thick = size.width * 0.12;
    final thin = size.width * 0.07;
    final arc = (Offset.zero & size).deflate(thick / 2);
    Paint stroke(Color colour, double width) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = colour;
    canvas.drawArc(arc, 0, math.pi * 2, false, stroke(track, thin));
    final total = tally.total;
    if (total == 0) return;
    const top = -math.pi / 2;
    if (!marked) {
      final sweep = math.pi * 2 * (tally.right + tally.wrong) / total;
      if (sweep > 0) canvas.drawArc(arc, top, sweep, false, stroke(answered, thick));
      return;
    }
    final green = math.pi * 2 * tally.right / total;
    final red = math.pi * 2 * tally.wrong / total;
    if (green > 0) canvas.drawArc(arc, top, green, false, stroke(right, thick));
    if (red > 0) canvas.drawArc(arc, top + green, red, false, stroke(wrong, thin));
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.tally.right != tally.right ||
      old.tally.wrong != tally.wrong ||
      old.tally.notTried != tally.notTried ||
      old.marked != marked ||
      old.track != track ||
      old.right != right ||
      old.wrong != wrong ||
      old.answered != answered;
}
