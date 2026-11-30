import 'dart:math' as math;

import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

/// Widest a column of reading content should get (learner screens).
const readingWidth = 720.0;

/// Widest a form should get (settings and editors).
const formWidth = 760.0;

/// Padding that keeps a scrolling page's content centred and no wider than
/// [maxWidth] on big windows, with at least 16 px at the sides on phones.
/// The list itself stays full width, so it scrolls from anywhere.
EdgeInsets pagePadding(BuildContext context, {double maxWidth = readingWidth, double top = 16, double bottom = 24}) {
  final width = MediaQuery.sizeOf(context).width;
  final side = math.max(16.0, (width - maxWidth) / 2);
  return EdgeInsets.fromLTRB(side, top, side, bottom);
}

/// Centres [child] and limits its width, for content that isn't a list
/// (bottom bars, dialogs' bodies).
class MaxWidth extends StatelessWidget {
  const MaxWidth({super.key, this.maxWidth = readingWidth, required this.child});

  final double maxWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        // Only as tall as the content (it is used in bottom bars).
        heightFactor: 1,
        child: ConstrainedBox(constraints: BoxConstraints(maxWidth: maxWidth), child: child),
      );
}

/// Section heading used on every page, with consistent space around it.
class SectionHeading extends StatelessWidget {
  const SectionHeading(this.text, {super.key, this.first = false});

  final String text;

  /// The first heading on a page gets less space above it.
  final bool first;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(top: first ? 0 : 24, bottom: 8),
        child: Text(text, style: context.theme.typography.body.lg.copyWith(fontWeight: FontWeight.w600, color: context.theme.colors.foreground)),
      );
}

final _nbsp = String.fromCharCode(0xA0); // non-breaking space

final _unitGap = RegExp(r'(\d) (?=(?:mA|kA|A|kV|V|kW|W|ms|s|mm²|mm|m|MΩ|kΩ|Ω|Hz|°C|%|min)(?![A-Za-z]))');

/// Joins a number to its unit with a non-breaking space ("32 A", "0.4 s"),
/// so a line never breaks between them.
String keepUnitsTogether(String text) => text.replaceAllMapped(_unitGap, (m) => '${m[1]}$_nbsp');
