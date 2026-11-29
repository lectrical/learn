import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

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
    if (!file.existsSync()) {
      final scheme = Theme.of(context).colorScheme;
      return Container(
        key: const Key('image-missing'),
        height: 120,
        margin: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.broken_image_outlined, color: scheme.onSurfaceVariant),
            const SizedBox(height: 4),
            Text('Image missing', style: TextStyle(color: scheme.onSurfaceVariant)),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: GestureDetector(
        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => Scaffold(
            appBar: AppBar(),
            backgroundColor: Colors.black,
            body: InteractiveViewer(maxScale: 6, child: Center(child: Image.file(file))),
          ),
        )),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 260),
            child: Image.file(file, fit: BoxFit.contain),
          ),
        ),
      ),
    );
  }
}
