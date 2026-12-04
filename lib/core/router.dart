import 'package:go_router/go_router.dart';

import '../modules/module.dart';
import 'error_log_screen.dart';
import 'home_screen.dart';

/// Builds the app's routes: `/` is home, `/error-log` the error log, and each
/// module adds its own.
GoRouter buildRouter(List<LearningModule> modules, {String initialLocation = '/'}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => HomeScreen(modules: modules),
      ),
      GoRoute(path: '/error-log', builder: (context, state) => const ErrorLogScreen()),
      for (final m in modules) ...m.routes,
    ],
  );
}
