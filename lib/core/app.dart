import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../modules/registry.dart';
import 'router.dart';
import 'app_theme.dart';
import 'error_log.dart';
import 'settings.dart';
import 'themes.dart';

/// Shows a short message from code outside the widget tree (such as the
/// launch-time bank update). Does nothing before the app is on screen.
void showAppToast(String message) {
  final context = appToastKey.currentContext;
  if (context != null) showToast(context, message);
}

class LectricalApp extends ConsumerStatefulWidget {
  const LectricalApp({super.key});

  @override
  ConsumerState<LectricalApp> createState() => _LectricalAppState();
}

class _LectricalAppState extends ConsumerState<LectricalApp> {
  late final GoRouter _router = buildRouter(availableModules());

  @override
  void initState() {
    super.initState();
    // So an error can say which screen it happened on.
    _router.routerDelegate.addListener(_noteScreen);
  }

  @override
  void dispose() {
    _router.routerDelegate.removeListener(_noteScreen);
    super.dispose();
  }

  void _noteScreen() => currentScreen = _router.routerDelegate.currentConfiguration.uri.path;

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => MaterialApp.router(
        title: 'Lectrical Learn',
        debugShowCheckedModeBanner: false,
        theme: materialTheme(themeFor(settings.theme).light, desktop: isDesktopPlatform),
        darkTheme: materialTheme(themeFor(settings.theme).dark, desktop: isDesktopPlatform),
        themeMode: settings.themeMode,
        routerConfig: _router,
        // Screens are forui widgets; AppTheme gives them the same palette as
        // the Material theme above. Some packages (charts, markdown, file
        // picker) still use Flutter's built-in material library; the bridge
        // passes our theme to them. Remove it once they move to material_ui.
        // ignore: deprecated_member_use
        builder: (context, child) => AppTheme(child: MaterialUiCompatibilityBridge(child: child!)),
      ),
    );
  }
}
