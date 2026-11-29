import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../modules/registry.dart';
import 'router.dart';
import 'theme.dart';

class LectricalApp extends StatefulWidget {
  const LectricalApp({super.key});

  @override
  State<LectricalApp> createState() => _LectricalAppState();
}

class _LectricalAppState extends State<LectricalApp> {
  late final GoRouter _router = buildRouter(availableModules());

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Lectrical Learn',
      debugShowCheckedModeBanner: false,
      theme: lightTheme(appSeed),
      darkTheme: darkTheme(appSeed),
      themeMode: ThemeMode.system,
      routerConfig: _router,
      // Some packages (charts, markdown, file picker) still use Flutter's
      // built-in material library; the bridge passes our theme to them.
      // It is deliberately temporary: remove it once those packages move to
      // material_ui.
      // ignore: deprecated_member_use
      builder: (context, child) => MaterialUiCompatibilityBridge(child: child!),
    );
  }
}
