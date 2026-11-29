import 'mcq/mcq_module.dart';
import 'module.dart';

/// Every learning module in the app, in home-screen order.
/// Later: CalculatorsModule(), DocumentsModule(), FlashcardsModule().
const List<LearningModule> modules = [
  McqModule(),
];

/// The modules that can run on this platform.
List<LearningModule> availableModules() =>
    modules.where((m) => m.availableOnThisPlatform).toList();
