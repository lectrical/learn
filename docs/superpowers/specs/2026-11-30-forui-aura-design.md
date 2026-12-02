# Move the whole app to forui with the Aura theme — design

> 2 Dec 2026: the app now has a list of themes (`lib/core/themes.dart`). The **Dark style**
> choice below became **Theme**, and Aura's secondary text is `#a8a6b2`, so that it can be
> read on the coloured answer boxes.

## Why

The owner doesn't like the stock Material look. They chose the forui widget
library for the whole project (learner screens, settings and the Windows Author
area) and the Aura colour theme (github.com/daltonmenezes/aura-theme, MIT),
plus a light version of Aura that we design ourselves.

## Goals

- Every screen is built from forui widgets (`package:forui/forui.dart`) and
  looks like one app on the phone and on Windows.
- Three themes:
  - **Aura**: Aura's Dark palette.
  - **Aura Soft**: Aura's Dark Soft palette.
  - **Aura Light**: our own light version.
- Settings: **Appearance** (System / Light / Dark). When dark is in use, a
  **Dark style** choice picks Aura or Aura Soft.
- All text meets 4.5:1 contrast against its background, in every theme.

## Non-goals

- No change to banks, the bank format, sessions, scoring, the database,
  updates or publishing.
- No new features. Every screen keeps what it does today.

## Anti-goals (a failure even if it "works")

- A finished app that mixes Material-looking and forui-looking screens.
- Text that is harder to read than today (Aura's grey `#6d6d6d` is only
  3.5:1 on its background, so it is not used for text).
- Losing behaviour the tests cover today.

## Constraints

- forui **0.28.0** needs Flutter 3.50 / Dart 3.14 (we have both). It is built on
  `material_ui`, matching the project rule.
- forui is pre-1.0, so pin `^0.28.0` and expect breaking changes on upgrades.
- Plugins must support Android, iOS and Windows. forui is pure Dart.
- Test first. Keep the code plain; the owner maintains it.

## Approaches

1. **Foundation, then screens group by group, trial group first (chosen).**
   Unconverted screens get a matching Material look from
   `FThemeData.toApproximateMaterialTheme()`, so the app works throughout.
   The owner approves the trial screenshots before the rest is converted.
2. Convert everything in one pass. Rejected: the app is broken until the end,
   and the owner sees the result only once all of it is done.
3. Apply the forui colours to the Material widgets. Rejected: it isn't forui,
   which is what the owner asked for.

## Palettes

Aura's own values for the two dark themes. Values marked *ours* are filled in
where Aura has no value, or where its value fails contrast for text.

| Role | Aura | Aura Soft | Aura Light (ours) |
|---|---|---|---|
| Background | `#15141b` | `#15141b` | `#faf9fc` |
| Card / raised surface | `#1d1c25` *ours* | `#1d1c25` *ours* | `#ffffff` |
| Border | `#29263c` | `#29263c` | `#e3e0ee` |
| Text | `#edecee` | `#bdbdbd` | `#15141b` |
| Muted text | `#9e9ca8` *ours* | `#9e9ca8` *ours* | `#5f5c6e` |
| Disabled | `#6d6d6d` | `#6d6d6d` | `#a9a6b5` |
| Primary (fills) | `#a277ff` | `#8464c6` | `#6c47d9` |
| Text on primary | `#15141b` | `#ffffff` | `#ffffff` |
| Correct | `#61ffca` | `#54c59f` | `#0a7f5c` |
| Wrong | `#ff6767` | `#c55858` | `#c62f2f` |
| Flag / warning | `#ffca85` | `#c7a06f` | `#9a5b00` |
| Hint / info | `#82e2ff` | `#6cb2c7` | `#0a6f90` |
| Selected row | `#29263c` | `#29263c` | `#ece7fb` |

Where Aura Soft's purple or red is used **as text** (4.0:1 and 4.3:1), the
builder lightens it just enough to reach 4.5:1. A test checks every text role
in every theme.

**Tints and text on status colours** (*ours*, for answer cards, the pass/fail
chip, the time-up banner, the low-time bar and the hint panel):
- **Tint:** each status colour (correct, wrong, flag, hint) laid over the card
  colour, 16% in the dark themes and 10% in Aura Light.
- **Text on a tint:** the normal text colour. The status colour goes on the
  border and the icon, never as the only signal.
- **Text on a solid status colour:** the background colour (`#15141b`) in the
  dark themes, white in Aura Light.

The contrast test covers all these pairs.

**Accents that stay** (*ours*): each bank's own colour (card stripe, progress
rings, Author tree dot) stays as a non-text accent, and the Author colour
swatches are unchanged. The module tile's hard-coded amber becomes Aura's
flag/orange colour.

## The how, as decided

- **Root.**
  - Keep `MaterialApp.router`; go_router, dialogs, markdown and fl_chart need it.
  - Its `theme` and `darkTheme` come from `toApproximateMaterialTheme()`.
  - Its `builder` wraps the app in `FTheme` (and forui's toaster).
- **Touch or desktop.** forui's touch sizing on Android/iOS, desktop sizing on
  Windows.
- **Theme code.**
  - `lib/core/themes.dart` is replaced by the three Aura themes.
  - The `correct` / `wrong` / `flag` / `hint` colours stay available through
    one small lookup, as `lib/core/theme.dart` does today.
- **Icons.** Lucide icons (forui's default) everywhere, instead of Material icons.
- **Font.** forui's bundled Inter.
- **Settings.**
  - The theme picker becomes Appearance plus Dark style.
  - The saved `appTheme` values from the old six themes (`blue`, `teal`, …)
    become `aura`.
- **Widget mapping** (the builder picks the closest forui widget where this
  leaves a choice):
  - `Scaffold` + `AppBar` → `FScaffold` + `FHeader`
  - `Card` → `FCard`
  - `ListTile` / switch and checkbox tiles → `FTile` / `FTileGroup`, or `FItem`
  - `FilledButton` / `OutlinedButton` / `TextButton` / `IconButton` → `FButton`
    variants and icon buttons
  - `TextField` / `TextFormField` → `FTextField` / `FTextFormField`
  - chips and `SegmentedButton` → forui select groups, tabs or badges
  - `DropdownButtonFormField` → `FSelect`
  - `PopupMenuButton` → `FPopoverMenu`
  - `AlertDialog` / `showDialog` → forui dialog
  - bottom sheets → forui sheet
  - `SnackBar` → forui toast
  - progress indicators → forui progress
  - `Tooltip` → `FTooltip`
- **Kept, restyled from the theme.**
  - fl_chart (progress chart).
  - The markdown explanations.
  - The answer cards, question grid and question feedback (our own widgets,
    recoloured).
  - desktop_drop.
- **Order, one commit each, tests green at every step.**
  1. **Foundation:** add forui, the three themes, the contrast test, the new
     Appearance setting and the root wiring.
  2. **Trial:** learner home, bank screen, results and review. Take phone and
     Windows screenshots in all three themes. **Stop for the owner's
     approval.**
  3. Sessions, practice and mock setup, progress.
  4. Settings screens (MCQ settings, bank source, reports).
  5. Author area (shell, bank tree, question list and editor, phone preview,
     tests editor, bank settings, publishing).
  6. Remove leftover Material styling. Update `AGENTS.md`: build UI with forui;
     Material only for app plumbing and packages that need it.
- **Tests.**
  - Tests that look for Material widget types or tooltips switch to keys,
    text or semantics labels.
  - The screenshot harness renders all three themes and loads Inter.

## Left to the builder

- Exact forui widget for each case where the mapping above says "or".
- Long multi-line fields in the question editor. forui lists no text-area
  widget. Use `FTextField` with multiple lines if it supports them; otherwise
  keep a Material `TextField` styled from the theme, and note it.
- Spacing and sizes, following forui's defaults and `lib/core/layout.dart`.
