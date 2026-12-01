import 'package:bank_format/bank_format.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/app_theme.dart';
import '../../../../core/widgets/app_page.dart';
import '../mcq_providers.dart';

/// The bank's sections as a compact, indented checklist. Ticking a section
/// ticks the sections inside it.
class SectionChecklist extends StatelessWidget {
  const SectionChecklist({super.key, required this.bank, required this.selected, required this.onChanged});

  final Bank bank;
  final Set<String> selected;
  final void Function(String sectionId, bool on) onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    final type = context.theme.typography.body;
    return Column(children: [
      for (final (s, depth) in sectionsWithDepth(bank))
        Padding(
          padding: EdgeInsets.only(left: depth * 24.0),
          child: TapRow(
            child: FCheckbox(
            value: selected.contains(s.id),
            onChange: (on) => onChanged(s.id, on),
            semanticsLabel: s.title,
              label: Text(s.title, style: (depth == 0 ? type.md.copyWith(fontWeight: FontWeight.w600) : type.md).copyWith(color: c.text)),
            ),
          ),
        ),
    ]);
  }
}

/// A gentle note under a setup form: neutral when it's just information,
/// red only when nothing can start.
class AvailabilityNote extends StatelessWidget {
  const AvailabilityNote({super.key, required this.text, this.blocking = false});

  final String text;
  final bool blocking;

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    final colour = blocking ? c.wrongText : c.mutedText;
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(blocking ? FLucideIcons.circleAlert : FLucideIcons.info, size: 16, color: colour),
      const SizedBox(width: 6),
      Flexible(child: Text(text, textAlign: TextAlign.center, style: TextStyle(color: colour))),
    ]);
  }
}
