import 'package:flutter/foundation.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import 'aura.dart';

/// Windows (and other desktops) get forui's compact desktop sizing; phones
/// get the larger touch sizing.
bool get isDesktopPlatform => switch (defaultTargetPlatform) {
      TargetPlatform.windows || TargetPlatform.macOS || TargetPlatform.linux => true,
      _ => false,
    };

final _forui = <(String, bool), FThemeData>{};

/// The forui theme for [p]: forui's neutral theme with Aura's colours.
FThemeData foruiTheme(AuraPalette p, {required bool desktop}) => _forui.putIfAbsent((p.id, desktop), () {
      final base = p.isDark ? FColors.neutralDark : FColors.neutralLight;
      final colors = base.copyWith(
        background: p.background,
        foreground: p.text,
        primary: p.primary,
        primaryForeground: p.onPrimary,
        secondary: p.selected,
        secondaryForeground: p.text,
        muted: p.selected,
        mutedForeground: p.mutedText,
        destructive: p.wrong,
        destructiveForeground: p.onStatus,
        error: p.wrongText,
        errorForeground: p.onStatus,
        card: p.card,
        border: p.border,
      );
      return FThemeData(colors: colors, touch: !desktop, debugLabel: '${p.name} ${desktop ? 'desktop' : 'touch'}');
    });

/// A Material theme matching [p], for the Material plumbing that stays
/// (MaterialApp, charts, markdown). It also carries the palette, so any
/// widget can read it with `context.colours`.
ThemeData materialTheme(AuraPalette p, {required bool desktop}) =>
    foruiTheme(p, desktop: desktop).toApproximateMaterialTheme().copyWith(extensions: [AppColours(p)]);

/// Carries the [AuraPalette] in the Material theme.
class AppColours extends ThemeExtension<AppColours> {
  const AppColours(this.palette);

  final AuraPalette palette;

  @override
  AppColours copyWith({AuraPalette? palette}) => AppColours(palette ?? this.palette);

  @override
  AppColours lerp(AppColours? other, double t) => t < 0.5 || other == null ? this : other;
}

extension AppColoursContext on BuildContext {
  /// The palette in use (Aura Light when there is no app theme, as in some tests).
  AuraPalette get colours => Theme.of(this).extension<AppColours>()?.palette ?? auraLight;
}

/// Puts the forui theme and toaster around the app, using the palette of the
/// Material theme above it.
class AppTheme extends StatelessWidget {
  const AppTheme({super.key, required this.child, this.desktop});

  final Widget child;

  /// Desktop or touch sizing; defaults to [isDesktopPlatform].
  final bool? desktop;

  @override
  Widget build(BuildContext context) => FTheme(
        data: foruiTheme(context.colours, desktop: desktop ?? isDesktopPlatform),
        child: FToaster(child: child),
      );
}
