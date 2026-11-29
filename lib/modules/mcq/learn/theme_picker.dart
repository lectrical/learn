import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/settings.dart';
import '../../../core/themes.dart';

/// A tile for each colour theme, showing its app bar and accent. Tapping one
/// switches the whole app straight away.
class ThemePicker extends ConsumerWidget {
  const ThemePicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final t in appThemes)
            Builder(
              builder: (context) {
                final c = dark ? t.dark : t.light;
                final selected = settings.themeId == t.id;
                return Semantics(
                  selected: selected,
                  button: true,
                  label: t.name,
                  child: InkWell(
                    key: Key('theme-${t.id}'),
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => settings.setThemeId(t.id),
                    child: Container(
                      width: 112,
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(12)),
                      // Drawn on top, so the coloured strips don't hide the outline.
                      foregroundDecoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected ? scheme.primary : scheme.outlineVariant,
                          width: selected ? 2.5 : 1,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          Container(
                            height: 26,
                            color: c.bar,
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Container(
                              width: 34,
                              height: 5,
                              decoration: BoxDecoration(color: c.onBar, borderRadius: BorderRadius.circular(3)),
                            ),
                          ),
                          Container(
                            color: c.surface ?? scheme.surface,
                            padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  height: 14,
                                  decoration: BoxDecoration(color: c.primary, borderRadius: BorderRadius.circular(4)),
                                ),
                                const SizedBox(height: 6),
                                SizedBox(
                                  height: 30,
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          t.name,
                                          style: TextStyle(fontSize: 11, color: c.onSurface ?? scheme.onSurface),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      if (selected) Icon(Icons.check_circle, size: 16, color: c.primary),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
