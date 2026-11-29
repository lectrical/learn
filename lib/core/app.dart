import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../modules/registry.dart';
import 'router.dart';
import 'settings.dart';
import 'themes.dart';

/// Lets code outside the widget tree (such as the launch-time bank update) show
/// a snackbar.
final appMessengerKey = GlobalKey<ScaffoldMessengerState>();

class LectricalApp extends ConsumerStatefulWidget {
  const LectricalApp({super.key});

  @override
  ConsumerState<LectricalApp> createState() => _LectricalAppState();
}

class _LectricalAppState extends ConsumerState<LectricalApp> {
  late final GoRouter _router = buildRouter(availableModules());

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => MaterialApp.router(
        title: 'Lectrical Learn',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(themeById(settings.themeId), Brightness.light),
        darkTheme: buildTheme(themeById(settings.themeId), Brightness.dark),
        themeMode: settings.themeMode,
        routerConfig: _router,
        scaffoldMessengerKey: appMessengerKey,
        // Some packages (charts, markdown, file picker) still use Flutter's
        // built-in material library; the bridge passes our theme to them.
        // It is deliberately temporary: remove it once those packages move to
        // material_ui.
        // ignore: deprecated_member_use
        builder: (context, child) => MaterialUiCompatibilityBridge(child: child!),
      ),
    );
  }
}
