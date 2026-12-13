import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';
import '../palette.dart';

/// A group of related things: a box washed and edged in the group's colour,
/// with a heading. Fields inside keep a solid fill. Use this rather than
/// tinting a box yourself.
class AreaBox extends StatelessWidget {
  const AreaBox({super.key, required this.area, this.title, this.action, required this.children});

  final Area area;
  final String? title;

  /// A button at the right of the heading.
  final Widget? action;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    return _GroupBox(
      fill: c.wash(area),
      edge: c.area(area),
      edgeWidth: 1.5,
      title: title,
      action: action,
      children: children,
    );
  }
}

/// A group of settings or other things with none of the area meanings: like
/// an [AreaBox], but told apart by shade, with a plain edge. Neighbouring
/// shade boxes alternate [deep].
class ShadeBox extends StatelessWidget {
  const ShadeBox({super.key, this.title, this.deep = false, required this.children});

  final String? title;

  /// The deeper shade (`deepShade`) rather than `midShade`.
  final bool deep;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    return _GroupBox(
      fill: deep ? c.deepShade : c.midShade,
      edge: c.border,
      edgeWidth: 1,
      title: title,
      children: children,
    );
  }
}

/// The box both draw: filled, edged, with a heading and solid fields inside.
class _GroupBox extends StatelessWidget {
  const _GroupBox({
    required this.fill,
    required this.edge,
    required this.edgeWidth,
    this.title,
    this.action,
    required this.children,
  });

  final Color fill;
  final Color edge;
  final double edgeWidth;
  final String? title;
  final Widget? action;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    final heading = title;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: fill,
          border: Border.all(color: edge, width: edgeWidth),
          borderRadius: corners,
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FTheme(
            data: _onWash(context.theme, c),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (heading != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text(
                              heading,
                              style: context.theme.typography.body.md.copyWith(fontWeight: FontWeight.w700, color: c.text),
                            ),
                          ),
                        ),
                        ?action,
                      ],
                    ),
                  ),
                ...children,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// [theme] adjusted for a wash behind it: text fields and dropdowns filled so
/// the wash doesn't show through, and a switch that is off still visible.
FThemeData _onWash(FThemeData theme, AppPalette c) => theme.copyWith(
  textFieldStyles: .delta([.all(.delta(color: .delta([.all(c.background)])))]),
  selectStyle: .delta(fieldStyles: .delta([.all(.delta(color: .delta([.all(c.background)])))])),
  switchStyle: .delta(trackColor: .delta([.base(c.offTrack)])),
);
