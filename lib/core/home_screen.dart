import 'package:material_ui/material_ui.dart';

import '../modules/module.dart';
import 'layout.dart';
import 'widgets/app_page.dart';

/// The app's front page: one tile per learning module.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.modules});

  final List<LearningModule> modules;

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Lectrical Learn',
      body: ListView(
        padding: pagePadding(context, top: 8),
        children: [for (final m in modules) m.homeTile(context)],
      ),
    );
  }
}
