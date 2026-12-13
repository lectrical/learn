import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/app_theme.dart';
import '../../engine/place_choices.dart';
import 'answer_card.dart';

/// "Which chapter?" or "Which section?": the places to choose from, then
/// right or wrong with the right place marked.
class PlaceChoiceStep extends StatelessWidget {
  const PlaceChoiceStep({
    super.key,
    required this.heading,
    required this.step,
    required this.picked,
    required this.label,
    required this.onPick,
  });

  final String heading;
  final PlaceStep step;

  /// The place picked, or null before a pick.
  final String? picked;
  final String Function(String id) label;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    final type = context.theme.typography.body;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(FLucideIcons.bookOpen, size: 18, color: c.primaryText),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  heading,
                  style: type.lg.copyWith(fontWeight: FontWeight.w600, color: c.text),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          for (final (i, id) in step.choices.indexed)
            AnswerCard(
              letter: String.fromCharCode(65 + i),
              text: label(id),
              state: _stateFor(id),
              onTap: picked == null ? () => onPick(id) : null,
            ),
        ],
      ),
    );
  }

  AnswerState _stateFor(String id) {
    if (picked == null) return AnswerState.idle;
    if (id == picked) return id == step.correct ? AnswerState.correct : AnswerState.wrong;
    if (id == step.correct) return AnswerState.revealedCorrect;
    return AnswerState.idle;
  }
}
