import 'package:material_ui/material_ui.dart';

import '../../data/progress_db.dart';

/// Every question in a mock test as a numbered tile: filled when answered,
/// outlined when not, with a flag when flagged. Tapping one returns its index.
class QuestionGrid extends StatelessWidget {
  const QuestionGrid({super.key, required this.items, required this.current});

  final List<SessionItem> items;
  final int current;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final answered = items.where((i) => i.chosenIndex != null).length;
    final flagged = items.where((i) => i.flagged).length;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Questions', style: Theme.of(context).textTheme.titleMedium),
            Text('$answered answered · ${items.length - answered} unanswered · $flagged flagged'),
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
                        scheme: scheme,
                        onTap: () => Navigator.pop(context, i),
                      ),
                  ],
                ),
              ),
            ),
          ],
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
    required this.scheme,
    required this.onTap,
  });

  final int number;
  final bool answered;
  final bool flagged;
  final bool current;
  final ColorScheme scheme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: answered ? scheme.primary : null,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: current ? scheme.onSurface : scheme.primary, width: current ? 3 : 1.5),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text('$number', style: TextStyle(color: answered ? scheme.onPrimary : scheme.primary, fontWeight: FontWeight.bold)),
            if (flagged)
              Positioned(top: 2, right: 2, child: Icon(Icons.flag, size: 14, color: answered ? scheme.onPrimary : scheme.error)),
          ],
        ),
      ),
    );
  }
}
