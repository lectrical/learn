import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

/// A learning tool that plugs into the app: multiple choice, calculators,
/// documents, flashcards and so on.
///
/// To add a module, create a folder under `lib/modules/`, implement this
/// class, and add one line to `registry.dart`.
abstract class LearningModule {
  const LearningModule();

  /// Stable id, used in routes (`/<id>/...`) and settings.
  String get id;
  String get title;
  IconData get icon;
  Color get colour;

  /// Whether this module can run on the current platform.
  bool get availableOnThisPlatform => true;

  /// Routes the module owns. Paths should start with `/<id>`.
  List<RouteBase> get routes;

  /// The card shown for this module on the home screen.
  Widget homeTile(BuildContext context);

  /// Optional block shown on the settings screen.
  Widget? settingsSection(BuildContext context) => null;
}
