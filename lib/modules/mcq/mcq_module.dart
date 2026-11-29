import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../module.dart';

/// The multiple-choice module: practice, mock tests, progress, and (on
/// Windows) the author area.
class McqModule extends LearningModule {
  const McqModule();

  /// The author area (editing and publishing banks) is Windows-only.
  static bool get authorAvailable => Platform.isWindows;

  @override
  String get id => 'mcq';

  @override
  String get title => 'Multiple choice';

  @override
  IconData get icon => Icons.quiz;

  @override
  Color get colour => const Color(0xFFF5A623);

  @override
  List<RouteBase> get routes => const [];

  @override
  Widget homeTile(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: colour,
          foregroundColor: Colors.black,
          child: Icon(icon),
        ),
        title: Text(title),
        subtitle: Text(
          'Practice and mock tests',
          style: TextStyle(color: scheme.onSurfaceVariant),
        ),
      ),
    );
  }
}
