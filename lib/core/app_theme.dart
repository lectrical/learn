import 'package:flutter/foundation.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import 'aura.dart';
import 'palette.dart';

/// Windows (and other desktops) get forui's compact desktop sizing; phones
/// get the larger touch sizing.
bool get isDesktopPlatform => switch (defaultTargetPlatform) {
  TargetPlatform.windows || TargetPlatform.macOS || TargetPlatform.linux => true,
  _ => false,
};

/// House rule: corners are very slightly rounded — never sharp, never round.
/// Everything uses this one radius (`test/core/corners_test.dart` checks).
const cornerRadius = 4.0;

/// [cornerRadius] on all four corners, for `BoxDecoration.borderRadius` and
/// `ClipRRect`.
const corners = BorderRadius.all(Radius.circular(cornerRadius));

/// forui's corner sizes, all set to the one slight radius.
const _slight = FBorderRadius(
  xs2: corners,
  xs: corners,
  sm: corners,
  md: corners,
  lg: corners,
  xl: corners,
  xl2: corners,
  xl3: corners,
  pill: corners,
);

final _forui = <(String, bool), FThemeData>{};

/// The forui theme for [p]: forui's neutral theme with its colours.
FThemeData foruiTheme(AppPalette p, {required bool desktop}) => _forui.putIfAbsent((p.id, desktop), () {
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
  final inherited = FTypography.inherit(colors: colors, touch: !desktop);
  final typography = FTypography(display: _readable(inherited.display), body: _readable(inherited.body));
  final style = FStyle.inherit(colors: colors, typography: typography, touch: !desktop).copyWith(
    borderRadius: _slight,
    focusedOutlineStyle: const .delta(borderRadius: corners),
  );
  final theme = FThemeData(
    colors: colors,
    touch: !desktop,
    typography: typography,
    style: desktop ? style : style.copyWith(sizes: _androidSizes),
    debugLabel: '${p.name} ${desktop ? 'desktop' : 'touch'}',
  );
  return desktop ? theme : _androidTapTargets(theme);
});

/// On phones everything you tap is at least 48 × 48, Android's minimum
/// (forui's phone sizes follow iOS's 44). Windows keeps the compact sizes.
FThemeData _androidTapTargets(FThemeData theme) {
  const tall = BoxConstraints(minWidth: 48, minHeight: 48);
  return theme.copyWith(
    buttonStyles: .delta([
      .all(
        .delta([
          .all(
            const FButtonStyleDelta.delta(
              contentStyle: FButtonContentStyleDelta.delta(constraints: tall),
              iconContentStyle: FButtonIconContentStyleDelta.delta(constraints: tall),
            ),
          ),
        ]),
      ),
    ]),
    // Header icons are 22 px; 13 px of padding all round makes 48.
    headerStyles: .delta([
      .all(
        const FHeaderStyleDelta.delta(
          actionStyle: FHeaderActionStyleDelta.delta(padding: EdgeInsetsGeometryDelta.value(EdgeInsets.all(13))),
        ),
      ),
    ]),
  );
}

const _androidSizes = FSizes(field: (xs: 40, sm: 48, md: 48, lg: 52), item: 48, tile: 52, calendar: 48);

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
ThemeData materialTheme(AppPalette p, {required bool desktop}) =>
    foruiTheme(p, desktop: desktop).toApproximateMaterialTheme().copyWith(extensions: [AppColours(p)]);

/// Carries the [AppPalette] in the Material theme.
class AppColours extends ThemeExtension<AppColours> {
  const AppColours(this.palette);

  final AppPalette palette;

  @override
  AppColours copyWith({AppPalette? palette}) => AppColours(palette ?? this.palette);

  @override
  AppColours lerp(AppColours? other, double t) => t < 0.5 || other == null ? this : other;
}

extension AppColoursContext on BuildContext {
  /// The palette in use (Aura Light when there is no app theme, as in some tests).
  AppPalette get colours => Theme.of(this).extension<AppColours>()?.palette ?? auraLight;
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
    // Tapping a toast must not "expand" it: that stops its timer, and on a
    // phone it would then never go away.
    child: FToaster(
      style: const .delta(expandBehavior: FToasterExpandBehavior.disabled),
      child: KeyedSubtree(key: appToastKey, child: child),
    ),
  );
}

/// Inside the toaster, so code outside the widget tree can show a toast.
final appToastKey = GlobalKey(debugLabel: 'toasts');

/// Shows a short message. It goes away by itself after a few seconds, and can
/// always be closed sooner: tapped, swiped away in any direction, or closed
/// with its ✕.
void showToast(BuildContext context, String message) {
  showRawFToast(
    context: context,
    swipeToDismiss: const [AxisDirection.up, AxisDirection.down, AxisDirection.left, AxisDirection.right],
    dismissThreshold: 0.3,
    // forui pauses a toast's timer when it is tapped, which on a phone leaves
    // it on screen for good. Catching the tap here closes it instead.
    builder: (context, entry) => GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: entry.dismiss,
      child: FToast(
        title: Text(message),
        suffix: FButton.icon(
          variant: .ghost,
          size: .sm,
          semanticsLabel: 'Dismiss',
          onPress: entry.dismiss,
          child: const Icon(FLucideIcons.x, size: 16),
        ),
      ),
    ),
  );
}
