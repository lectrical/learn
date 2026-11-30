import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/aura.dart';
import '../../../core/settings.dart';

/// Appearance (System, Light or Dark) and, unless Light is chosen, which dark
/// style to use. Changes apply to the whole app straight away.
class ThemePicker extends ConsumerWidget {
  const ThemePicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final mode = settings.themeMode;
        FTile option({required Key key, required IconData icon, required String title, required bool selected, required VoidCallback onPress}) =>
            FTile(
              key: key,
              prefix: Icon(icon),
              title: Text(title),
              suffix: selected ? const Icon(FLucideIcons.check) : null,
              selected: selected,
              semanticsLabel: title,
              onPress: onPress,
            );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FTileGroup(
              label: const Text('Appearance'),
              children: [
                for (final (m, icon, title) in [
                  (ThemeMode.system, FLucideIcons.sunMoon, 'System'),
                  (ThemeMode.light, FLucideIcons.sun, 'Light'),
                  (ThemeMode.dark, FLucideIcons.moon, 'Dark'),
                ])
                  option(
                    key: Key('appearance-${m.name}'),
                    icon: icon,
                    title: title,
                    selected: mode == m,
                    onPress: () => settings.setThemeMode(m),
                  ),
              ],
            ),
            if (mode != ThemeMode.light) ...[
              const SizedBox(height: 16),
              FTileGroup(
                label: const Text('Dark style'),
                description: const Text('Aura Soft has dimmer colours, easier on the eyes for long sessions.'),
                children: [
                  for (final p in darkStyles)
                    option(
                      key: Key('dark-style-${p.id}'),
                      icon: FLucideIcons.palette,
                      title: p.name,
                      selected: settings.darkStyle == p.id,
                      onPress: () => settings.setDarkStyle(p.id),
                    ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}
