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
      final type = FTypography.inherit(colors: colors, touch: !desktop);
      return FThemeData(
        colors: colors,
        touch: !desktop,
        typography: FTypography(display: _readable(type.display), body: _readable(type.body)),
        debugLabel: '${p.name} ${desktop ? 'desktop' : 'touch'}',
      );
    });

/// forui's larger text sizes come with very loose line spacing (up to 2.5
/// lines' worth); questions and explanations read better closer together.
FTypeface _readable(FTypeface t) {
  TextStyle body(TextStyle s) => s.copyWith(height: 1.4);
  TextStyle heading(TextStyle s) => s.copyWith(height: 1.3);
  return t.copyWith(
    xs: body(t.xs),
    sm: body(t.sm),
    md: body(t.md),
    lg: body(t.lg),
    xl: heading(t.xl),
    xl2: heading(t.xl2),
    xl3: heading(t.xl3),
  );
}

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
        child: FToaster(child: KeyedSubtree(key: appToastKey, child: child)),
      );
}

/// Inside the toaster, so code outside the widget tree can show a toast.
final appToastKey = GlobalKey(debugLabel: 'toasts');

/// Shows a short message at the bottom of the screen.
void showToast(BuildContext context, String message) {
  showFToast(context: context, title: Text(message));
}
