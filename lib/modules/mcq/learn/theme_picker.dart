import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/palette.dart';
import '../../../core/settings.dart';
import '../../../core/themes.dart';

/// Appearance (System, Light or Dark) and the theme. Changes apply to the
/// whole app straight away.
class ThemePicker extends ConsumerWidget {
  const ThemePicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final isDark = context.colours.isDark;
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final mode = settings.themeMode;
        final theme = themeFor(settings.theme);
        FTile option({
          required Key key,
          required Widget prefix,
          required String title,
          required bool selected,
          required VoidCallback onPress,
        }) => FTile(
          key: key,
          prefix: prefix,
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
                    prefix: Icon(icon),
                    title: title,
                    selected: mode == m,
                    onPress: () => settings.setThemeMode(m),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            FTileGroup(
              label: const Text('Theme'),
              description: const Text('Aura Soft has dimmer dark colours. In Light it looks the same as Aura.'),
              children: [
                for (final t in themes)
                  option(
                    key: Key('theme-${t.id}'),
                    prefix: ThemePreview(isDark ? t.dark : t.light),
                    title: t.name,
                    selected: t == theme,
                    onPress: () => settings.setTheme(t.id),
                  ),
                FTile(
                  key: const Key('theme-credits'),
                  prefix: const Icon(FLucideIcons.info),
                  title: const Text('Theme credits'),
                  suffix: const Icon(FLucideIcons.chevronRight),
                  onPress: () => context.push('/mcq/settings/theme-credits'),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// A tiny picture of a theme: a card with a line of text and a button.
class ThemePreview extends StatelessWidget {
  const ThemePreview(this.palette, {super.key});

  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    Widget bar(Color colour, double width, double height) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(color: colour, borderRadius: corners),
    );
    return Container(
      width: 52,
      height: 36,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: palette.background,
        border: Border.all(color: palette.border),
        borderRadius: corners,
      ),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: palette.card, borderRadius: corners),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [bar(palette.text, 26, 3), bar(palette.mutedText, 18, 3), bar(palette.primary, 34, 8)],
        ),
      ),
    );
  }
}
