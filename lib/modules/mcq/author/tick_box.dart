import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';

/// A tick box that can also be partly ticked, for "select all" when only some
/// things are chosen. forui's FCheckbox has no partly ticked state, so both the
/// "select all" box and the boxes it controls use this, to look alike.
class TickBox extends StatelessWidget {
  const TickBox({super.key, required this.value, required this.onPress, required this.semanticsLabel});

  /// true when ticked, false when empty, null when partly ticked.
  final bool? value;

  /// Null when there is nothing to tick.
  final VoidCallback? onPress;

  /// Read out by screen readers, e.g. "Select all".
  final String semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    final filled = value != false;
    return MergeSemantics(
      child: Semantics(
        mixed: value == null,
        child: FTappable(
          onPress: onPress,
          semanticsLabel: semanticsLabel,
          semanticsButton: false,
          semanticsChecked: value == true,
          child: SizedBox.square(
            dimension: 48,
            child: Center(
              child: Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: filled ? c.primary : c.background,
                  border: Border.all(color: filled ? c.primary : c.mutedText, width: 1.5),
                  borderRadius: corners,
                ),
                // The tick or dash, not just the fill, says which it is.
                child: filled
                    ? Icon(value == true ? FLucideIcons.check : FLucideIcons.minus, size: 14, color: c.onPrimary)
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
