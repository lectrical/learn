import 'package:go_router/go_router.dart';

import '../modules/module.dart';
import 'home_screen.dart';

/// Builds the app's routes: `/` is home, and each module adds its own.
GoRouter buildRouter(List<LearningModule> modules, {String initialLocation = '/'}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => HomeScreen(modules: modules),
      ),
      for (final m in modules) ...m.routes,
    ],
  );
}
