import 'package:bank_format/bank_format.dart';
import 'package:material_ui/material_ui.dart';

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
    final text = Theme.of(context).textTheme;
    return Column(children: [
      for (final (s, depth) in sectionsWithDepth(bank))
        InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => onChanged(s.id, !selected.contains(s.id)),
          child: Padding(
            padding: EdgeInsets.only(left: depth * 24.0),
            child: Row(children: [
              Checkbox(value: selected.contains(s.id), onChanged: (on) => onChanged(s.id, on ?? false)),
              const SizedBox(width: 4),
              Expanded(
                child: Text(s.title, style: depth == 0 ? text.bodyLarge : text.bodyMedium),
              ),
            ]),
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
    final scheme = Theme.of(context).colorScheme;
    final colour = blocking ? scheme.error : scheme.onSurfaceVariant;
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(blocking ? Icons.error_outline : Icons.info_outline, size: 16, color: colour),
      const SizedBox(width: 6),
      Flexible(child: Text(text, textAlign: TextAlign.center, style: TextStyle(color: colour))),
    ]);
  }
}
