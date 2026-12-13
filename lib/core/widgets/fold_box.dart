import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';
import '../palette.dart';
import 'area_box.dart';

/// An [AreaBox] that folds away when it isn't the one being used.
///
/// Open, it is an [AreaBox] with [children]. Folded with nothing chosen, it is
/// one line, "Topic  Any  ›", that opens it. Folded with something chosen, it
/// shows [folded] under a heading that opens it.
class FoldBox extends StatelessWidget {
  const FoldBox({
    super.key,
    required this.area,
    required this.title,
    required this.open,
    required this.onOpen,
    this.folded,
    this.action,
    required this.children,
  });

  final Area area;
  final String title;
  final bool open;

  /// Called when the folded box is tapped.
  final VoidCallback onOpen;

  /// What is chosen, shown while folded. Null when nothing is.
  final Widget? folded;

  /// A button at the right of the heading.
  final Widget? action;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (open) {
      return AreaBox(
        area: area,
        title: title,
        action: action,
        children: children,
      );
    }
    final c = context.colours;
    final type = context.theme.typography.body;
    final chosen = folded;
    final heading = Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: type.md.copyWith(fontWeight: FontWeight.w700, color: c.text),
          ),
        ),
        if (chosen == null)
          Text('Any', style: type.sm.copyWith(color: c.mutedText)),
        const SizedBox(width: 6),
        Icon(FLucideIcons.chevronDown, size: 18, color: c.mutedText),
      ],
    );
    final tappableHeading = FTappable(
      behavior: HitTestBehavior.opaque,
      semanticsLabel: chosen == null ? '$title: any' : title,
      excludeSemantics: true,
      onPress: onOpen,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Center(child: heading),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.wash(area),
          border: Border.all(color: c.area(area), width: 1.5),
          borderRadius: corners,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: tappableHeading),
                ?action,
              ],
            ),
            if (chosen != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: chosen,
              ),
          ],
        ),
      ),
    );
  }
}
