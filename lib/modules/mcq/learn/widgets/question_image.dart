import 'dart:io';

import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../../../core/app_theme.dart';

/// A question's picture. Tap to view full screen with pinch-to-zoom. A missing
/// file shows a placeholder instead of breaking the question.
class QuestionImage extends StatelessWidget {
  const QuestionImage({super.key, required this.path, required this.bankFolderPath});

  /// Relative to the bank folder, e.g. `images/table-41-1.png`. Null = none.
  final String? path;
  final String bankFolderPath;

  @override
  Widget build(BuildContext context) {
    final rel = path;
    if (rel == null) return const SizedBox.shrink();
    final file = File(p.joinAll([bankFolderPath, ...rel.split('/')]));
    final c = context.colours;
    if (!file.existsSync()) {
      return Container(
        key: const Key('image-missing'),
        height: 120,
        margin: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(color: c.selected, borderRadius: BorderRadius.circular(12)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(FLucideIcons.imageOff, color: c.mutedText),
            const SizedBox(height: 4),
            Text('Image missing', style: TextStyle(color: c.mutedText)),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: FTappable(
        semanticsLabel: 'Open picture full screen',
        onPress: () => Navigator.of(context).push(PageRouteBuilder<void>(
          pageBuilder: (context, _, _) => FScaffold(
            childPad: false,
            header: FHeader.nested(
              prefixes: [FHeaderAction.x(onPress: () => Navigator.pop(context), semanticsLabel: 'Close')],
            ),
            child: ColoredBox(
              color: const Color(0xFF000000),
              child: InteractiveViewer(maxScale: 6, child: Center(child: Image.file(file))),
            ),
          ),
        )),
        // Full width and at least 48 px tall, so it is easy to tap even
        // while the picture is still loading.
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: double.infinity, minHeight: 48, maxHeight: 260),
            child: Image.file(file, fit: BoxFit.contain),
          ),
        ),
      ),
    );
  }
}
