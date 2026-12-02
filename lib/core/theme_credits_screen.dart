import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'layout.dart';
import 'widgets/app_page.dart';

/// Who made the themes, and the licence files that must travel with them.
const _credits = [
  ('Aura', 'By Dalton Menezes. Used for Aura and Aura Soft.', 'assets/licences/aura.txt'),
  (
    'tweakcn',
    'Used for the other themes, with some shades changed to make text easier to read.',
    'assets/licences/tweakcn.txt',
  ),
  ('Catppuccin', 'The colours of the Catppuccin theme.', 'assets/licences/catppuccin.txt'),
];

final _licenceProvider = FutureProvider.autoDispose.family<String, String>((ref, file) => rootBundle.loadString(file));

class ThemeCreditsScreen extends ConsumerWidget {
  const ThemeCreditsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = context.theme.typography.body;
    final c = context.colours;
    return AppPage(
      title: 'Theme credits',
      body: SingleChildScrollView(
        padding: pagePadding(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (name, about, file) in _credits)
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: type.lg.copyWith(fontWeight: FontWeight.w600, color: c.text),
                    ),
                    const SizedBox(height: 4),
                    Text(about, style: type.sm.copyWith(color: c.text)),
                    const SizedBox(height: 12),
                    Text(ref.watch(_licenceProvider(file)).value ?? '', style: type.xs.copyWith(color: c.mutedText)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
