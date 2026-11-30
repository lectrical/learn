import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/app_theme.dart';
import '../../data/progress_db.dart';

/// Every question in a mock test as a numbered tile: filled when answered,
/// outlined when not, with a flag when flagged. Tapping one returns its index.
class QuestionGrid extends StatelessWidget {
  const QuestionGrid({super.key, required this.items, required this.current});

  final List<SessionItem> items;
  final int current;

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    final type = context.theme.typography.body;
    final answered = items.where((i) => i.chosenIndex != null).length;
    final flagged = items.where((i) => i.flagged).length;
    return ColoredBox(
      color: c.card,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Questions', style: type.lg.copyWith(fontWeight: FontWeight.w600, color: c.text)),
              Text('$answered answered · ${items.length - answered} unanswered · $flagged flagged',
                  style: type.sm.copyWith(color: c.mutedText)),
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (var i = 0; i < items.length; i++)
                        _Tile(
                          key: Key('grid-${i + 1}'),
                          number: i + 1,
                          answered: items[i].chosenIndex != null,
                          flagged: items[i].flagged,
                          current: i == current,
                          onTap: () => Navigator.pop(context, i),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    super.key,
    required this.number,
    required this.answered,
    required this.flagged,
    required this.current,
    required this.onTap,
  });

  final int number;
  final bool answered;
  final bool flagged;
  final bool current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    return FTappable(
      onPress: onTap,
      semanticsLabel: 'Question $number${answered ? ', answered' : ''}${flagged ? ', flagged' : ''}',
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: answered ? c.primary : null,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: current ? c.text : c.primary, width: current ? 3 : 1.5),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text('$number',
                style: TextStyle(color: answered ? c.onPrimary : c.primaryText, fontWeight: FontWeight.bold)),
            if (flagged)
              Positioned(top: 2, right: 2, child: Icon(FLucideIcons.flag, size: 14, color: answered ? c.onPrimary : c.flag)),
          ],
        ),
      ),
    );
  }
}
