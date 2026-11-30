# forui + Aura Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Rebuild every screen with forui widgets and the Aura themes (Aura, Aura Soft, our Aura Light), without changing what any screen does.

**Architecture:**
- **Theme layer:** one palette class holds each theme's colours. From it we build:
  - the forui theme (`FThemeData`);
  - a matching Material theme for the plumbing that stays (`MaterialApp`, markdown, charts), via `toApproximateMaterialTheme()`;
  - a `ThemeExtension`, so any widget can read the status colours.
- **Root:** `MaterialApp.router` stays, with `FTheme` and the toaster inserted in its `builder`.
- **Screens:** converted in groups. A test that scans `lib/` for Material widgets keeps an allow-list of files not converted yet, and the list shrinks with each task.

**Tech Stack:** Flutter 3.50.1, Dart 3.14, forui ^0.28.0 (Lucide icons, Inter), material_ui, Riverpod 3, go_router 18, fl_chart, flutter_markdown_plus.

**Spec:** `docs/superpowers/specs/2026-11-30-forui-aura-design.md`

## Global Constraints

- **forui `^0.28.0`.** It needs Flutter 3.50 / Dart 3.14. Import it as `package:forui/forui.dart`.
- **Material stays for plumbing only:** `MaterialApp`, `MaterialUiCompatibilityBridge`, the markdown stylesheet and fl_chart. Where Material is still needed, import it from `package:material_ui/material_ui.dart`, never `flutter/material.dart`.
- **Contrast:** every text/background pair is at least 4.5:1 in all three themes.
- **Palette values** are exactly as in the spec's table. Only the values the spec marks *ours* or "lightened for text" are chosen here.
- **No behaviour changes.** Every existing test's intent survives; only its finders may change.
- **Status is never shown by colour alone.** Every status keeps its icon and label.
- **Touch or desktop sizing:** forui touch sizing on Android/iOS, desktop on Windows, chosen with `defaultTargetPlatform`. Tests default to Android, so touch.
- **Settings keys:** `themeMode` (System/Light/Dark, unchanged) and a new `darkStyle` (`aura` | `aura-soft`, default `aura`). The old `appTheme` key is no longer read.
- **Commits:** one commit per task, all tests green, `flutter analyze` clean. Run Flutter as `C:\dev\flutter\bin\flutter.bat` (it isn't on PATH).

## Review Focus

1. **Phone set to System appearance, system in dark mode.** The forui widgets must turn dark along with the Material plumbing, using the chosen dark style. Owned by Task 1.
2. **Narrow phones (320 px wide) with touch sizing.** Answer cards, question feedback chips and the session footer must not overflow. Owned by Tasks 2 and 3.
3. **Typing in the question editor while autosave runs.** The fixed behaviour (no lost keystrokes, the "fix the file" message) must survive the move to forui text fields. Owned by Task 5.
4. **Messages from outside the widget tree.** The launch-time "banks updated" message must still appear once SnackBars become toasts. Owned by Task 4.
5. **Escape and Enter on Windows.** Converted dialogs must still close on Escape and confirm with their primary button. Owned by Task 5.

---

### Task 1: Foundation — forui, Aura palettes, theme plumbing, Appearance setting

**Files:**
- Modify: `pubspec.yaml` (add `forui: ^0.28.0`)
- Create: `lib/core/aura.dart`, `lib/core/app_theme.dart`
- Delete: `lib/core/theme.dart`, `lib/core/themes.dart`
- Modify: `lib/core/app.dart`, `lib/core/settings.dart`, `lib/modules/mcq/learn/theme_picker.dart`
- Modify: every file using `scheme.correct` / `onCorrect` / `correctContainer` / `wrong` / `onWrong` / `wrongContainer`. Find them with `grep -rn "correct\b\|wrong\b\|Container\b" lib`; expect `answer_card.dart`, `results_screen.dart`, `session_screen.dart`, `panels.dart`, `question_feedback.dart`, `question_grid.dart` and `progress_screen.dart`.
- Modify: `test/helpers/app_harness.dart`, `test/modules/mcq/author/author_screen_test.dart`, `test/screenshots/screens_test.dart`
- Test: rewrite `test/core/themes_test.dart`; adjust `test/core/layout_test.dart` (drop the six-theme card test); add `test/core/no_material_test.dart`

**Interfaces:**
- Produces, in `lib/core/aura.dart`:
  - `class AuraPalette` with `const` fields:
    - `id`, `name`, `brightness`;
    - `background`, `card`, `border`, `text`, `mutedText`, `disabled`;
    - `primary`, `onPrimary`, `primaryText`;
    - `correct`, `correctText`, `wrong`, `wrongText`, `flag`, `hint`;
    - `selected`.
  - Methods on `AuraPalette`:
    - `Color tint(Color status)`, which returns `Color.alphaBlend(status.withValues(alpha: brightness == Brightness.dark ? 0.16 : 0.10), card)`;
    - `Color get onStatus`, which returns `background` in the dark themes and white in light.
  - The three themes: `const auraDark`, `const auraSoft`, `const auraLight`.
  - `AuraPalette paletteFor(Brightness brightness, String darkStyle)`.
- Produces, in `lib/core/app_theme.dart`:
  - `FThemeData foruiTheme(AuraPalette p, {required bool desktop})`.
  - `ThemeData materialTheme(AuraPalette p, {required bool desktop})`: `foruiTheme(...).toApproximateMaterialTheme()`, with `AppColours(p)` added to `extensions`.
  - `class AppColours extends ThemeExtension<AppColours>`.
  - `extension AppColoursContext on BuildContext { AuraPalette get colours; }`.
  - `bool get isDesktopPlatform` (true on Windows, macOS and Linux).
  - `class AppTheme extends StatelessWidget`, with `required AuraPalette palette` and `required Widget child`. It wraps the child in `FTheme` and forui's toaster.
- Produces, in `settings.dart`:
  - `String get darkStyle` (default `'aura'`) and `Future<void> setDarkStyle(String)`.
  - `themeId` and `setThemeId` are removed.
- Produces, in `test/helpers/app_harness.dart`: the harness builds `MaterialApp.router` with `theme: materialTheme(auraLight, desktop: false)`, `darkTheme: materialTheme(auraDark, desktop: false)` and `builder: AppTheme`, using the palette that matches the platform brightness.

- [ ] **Step 1: Write the failing palette tests** in `test/core/themes_test.dart` (keep its `contrast()` helper). Assertions:

```dart
test('the spec palette values are used', () {
  expect(auraDark.background, const Color(0xFF15141B));
  expect(auraDark.primary, const Color(0xFFA277FF));
  expect(auraDark.correct, const Color(0xFF61FFCA));
  expect(auraDark.wrong, const Color(0xFFFF6767));
  expect(auraSoft.primary, const Color(0xFF8464C6));
  expect(auraSoft.text, const Color(0xFFBDBDBD));
  expect(auraLight.background, const Color(0xFFFAF9FC));
  expect(auraLight.primary, const Color(0xFF6C47D9));
});

test('every text pair is readable in every theme', () {
  for (final p in [auraDark, auraSoft, auraLight]) {
    void ok(Color fg, Color bg, String what) =>
        expect(contrast(fg, bg), greaterThanOrEqualTo(4.5), reason: '${p.name}: $what');
    for (final (bg, where) in [(p.background, 'page'), (p.card, 'card')]) {
      ok(p.text, bg, 'text on $where');
      ok(p.mutedText, bg, 'muted on $where');
      ok(p.primaryText, bg, 'primary text on $where');
      ok(p.correctText, bg, 'correct text on $where');
      ok(p.wrongText, bg, 'wrong text on $where');
    }
    ok(p.onPrimary, p.primary, 'on primary');
    for (final s in [p.correct, p.wrong, p.flag, p.hint]) {
      ok(p.text, p.tint(s), 'text on tint $s');
    }
    ok(p.onStatus, p.correct, 'on correct');
    ok(p.onStatus, p.wrong, 'on wrong');
  }
});

test('dark style picks the dark palette; light is always Aura Light', () {
  expect(paletteFor(Brightness.dark, 'aura'), same(auraDark));
  expect(paletteFor(Brightness.dark, 'aura-soft'), same(auraSoft));
  expect(paletteFor(Brightness.dark, 'unknown'), same(auraDark));
  expect(paletteFor(Brightness.light, 'aura-soft'), same(auraLight));
});

test('dark style defaults to aura, persists, and the old appTheme is ignored', () async {
  final s = await settingsWith({'appTheme': 'teal'});
  expect(s.darkStyle, 'aura');
  await s.setDarkStyle('aura-soft');
  expect(SettingsRepository(await SharedPreferences.getInstance(), MemorySecretStore()).darkStyle, 'aura-soft');
});
```

Plus widget tests:
- `'System appearance follows the platform into the chosen dark style'`: set `tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark` and `darkStyle` `aura-soft`, pump `LectricalApp`, then expect `FTheme.of(context).colors.background == auraSoft.background` and `context.colours == auraSoft`. Covers Review Focus 1.
- `'Settings offers Appearance and Dark style'`: on `/mcq/settings`, tapping `Key('appearance-dark')` sets `themeMode` to dark, and tapping `Key('dark-style-aura-soft')` sets `darkStyle`. This replaces the old theme-picker tests.

- [ ] **Step 2: Write `test/core/no_material_test.dart`.** It reads every `lib/**/*.dart` file except `*.g.dart`, and fails for any file not in `stillMaterial` that matches:

```dart
RegExp(r'\b(Scaffold|AppBar|ListTile|Card|FilledButton|OutlinedButton|TextButton|IconButton|TextField|TextFormField|SwitchListTile|CheckboxListTile|SegmentedButton|FilterChip|ChoiceChip|Chip|AlertDialog|SnackBar|LinearProgressIndicator|CircularProgressIndicator|PopupMenuButton|DropdownButtonFormField|Tooltip|InkWell)\(')
```

- `stillMaterial` starts as every file that matches today.
- Task 1 removes only `lib/modules/mcq/learn/theme_picker.dart`.
- The failure message names each file and the first matching line.

- [ ] **Step 3: Run the new tests; they should fail.**
Run: `C:\dev\flutter\bin\flutter.bat test test/core`
Expected: compile errors (`aura.dart` and `darkStyle` don't exist yet) and a no-Material failure for `theme_picker.dart`.

- [ ] **Step 4: Implement the foundation.**
  - `flutter pub add forui:^0.28.0`.
  - Write `aura.dart` with the spec palette.
    - Choose `primaryText` and `wrongText` for Aura Soft by lightening `#8464c6` and `#c55858` until the test passes.
    - In the other themes, `*Text` equals the fill colour, except Aura Light where the fills are already dark.
  - Write `app_theme.dart`.
    - Start `foruiTheme` from forui's neutral theme, `.touch` or `.desktop`, and replace its `FColors` from the palette.
    - Before mapping roles, read forui's `FColors` fields with `read_package_uris` on `package:forui/src/theme/colors.dart`.
  - Rewire `app.dart`:
    - `theme` is `materialTheme(auraLight, …)`; `darkTheme` is `materialTheme(paletteFor(Brightness.dark, settings.darkStyle), …)`.
    - Keep `themeMode` from settings.
    - `builder`: `AppTheme(palette: Theme.of(context).extension<AppColours>()!.palette, child: MaterialUiCompatibilityBridge(child: child!))`.
  - Replace every `scheme.correct…` / `scheme.wrong…` use with `context.colours.…`, `tint()` and `onStatus`.
  - Rewrite `theme_picker.dart` as two forui select groups or tiles: Appearance (`appearance-system/light/dark`), and Dark style (`dark-style-aura` / `dark-style-aura-soft`), shown unless appearance is Light.
  - Delete `theme.dart` and `themes.dart`, then fix the harness, `author_screen_test.dart` and the screenshot harness to use `materialTheme` and `AppTheme`.

- [ ] **Step 5: Run the whole suite.**
Run: `C:\dev\flutter\bin\flutter.bat test; C:\dev\flutter\bin\flutter.bat analyze`
Expected: all pass (3 screenshot tests skipped); `No issues found!`

- [ ] **Step 6: Commit.** `feat: Aura themes and forui foundation`

---

### Task 2: Trial screens — home, bank, results and review

**Files:**
- Create: `lib/core/widgets/app_page.dart`
- Modify: `lib/core/home_screen.dart`, `lib/modules/mcq/mcq_module.dart` (module tile: amber becomes `colours.flag`), `lib/modules/mcq/learn/mcq_home_screen.dart`, `bank_screen.dart`, `results_screen.dart`, `widgets/answer_card.dart`, `widgets/panels.dart`, `widgets/question_feedback.dart`
- Modify: `lib/core/layout.dart` (keep `pagePadding` and `MaxWidth`; `SectionHeading` uses forui typography)
- Test: `test/modules/mcq/learn/results_feedback_test.dart` (finders), `test/core/no_material_test.dart` (shrink the allow-list), `test/screenshots/screens_test.dart`

**Interfaces:**
- Consumes: `context.colours`, `AppTheme`, `materialTheme` from Task 1.
- Produces: `class AppPage extends StatelessWidget`, with `required String title`, `List<Widget> actions = const []`, `VoidCallback? onClose` (shows an ✕ that pops, or goes to `/mcq` when given), `Widget? footer` and `required Widget body`. It is `FScaffold` with an `FHeader.nested` and a back button when the route can pop. Later tasks use it for every screen.

- [ ] **Step 1: Remove this task's files from `stillMaterial`, and add a narrow-phone test.** In `results_feedback_test.dart`:
  - add `('narrow', Size(320, 640))` to the size loop;
  - keep its assertions, with chip keys `feedback-N` and semantics labels unchanged. This covers Review Focus 2.
- [ ] **Step 2: Run them; they should fail.**
Run: `C:\dev\flutter\bin\flutter.bat test test/core/no_material_test.dart test/modules/mcq/learn/results_feedback_test.dart`
Expected: the no-Material test fails, listing the eight files.
- [ ] **Step 3: Convert the files** using `AppPage` and the spec's widget mapping:
  - `FCard` for bank cards and panels;
  - `FButton` for the review and practise buttons;
  - `FBadge` for the Pass/Fail chip;
  - Lucide icons throughout.
  - Answer cards and feedback chips keep their keys, and take their colours from `context.colours` (tint, border = status colour, icon).
  - Markdown explanations build their stylesheet from `context.colours`.
- [ ] **Step 4: Run the whole suite.**
Run: `C:\dev\flutter\bin\flutter.bat test; C:\dev\flutter\bin\flutter.bat analyze`
Expected: all pass; `No issues found!`
- [ ] **Step 5: Render the trial screenshots.** Make `shoot` take a palette instead of a theme id. Load forui's bundled Inter font in `loadFonts()`; find its files with `rip_grep_packages` in forui's assets. Render screens 01, 02, 03, 13 and 14 for phone and window in Aura, Aura Soft and Aura Light, into the scratchpad. Look at every image for overflow, clipped text and colour.
Run: `$env:SHOTS_DIR='<scratchpad>\shots'; C:\dev\flutter\bin\flutter.bat test test/screenshots`
- [ ] **Step 6: Commit.** `feat: forui trial screens — home, bank, results, review`
- [ ] **Step 7: STOP — the owner approves the trial screenshots** before Task 3. This is a decision gate in the spec. Send the images and wait.

---

### Task 3: Sessions, setup and progress

**Files:**
- Modify: `lib/modules/mcq/learn/session_screen.dart`, `practice_setup_screen.dart`, `mock_setup_screen.dart`, `progress_screen.dart`, `start_session.dart`, `widgets/question_grid.dart`, `widgets/section_checklist.dart`, `widgets/question_image.dart`
- Test: `mock_flow_test.dart`, `practice_flow_test.dart`, `progress_screen_test.dart`, `test/review_fixes/session_lifecycle_test.dart`, `c1_c3_test.dart`, `important_test.dart` (finders only); `no_material_test.dart`

**Interfaces:**
- Consumes: `AppPage`, `context.colours`.
- Produces: no new shared names. The tooltips the tests use (`All questions`, `Submit test`, `Flag`, `Hint`) stay available as `FTooltip` text and `Semantics` labels, so `find.bySemanticsLabel` works. Tests move from `find.byTooltip` to `find.bySemanticsLabel`.

- [ ] **Step 1: Remove these files from `stillMaterial`.** Switch the tests' `find.byTooltip(x)` and `find.widgetWithText(FilledButton, x)` to `find.bySemanticsLabel(x)` and `find.text(x)`. Add a 320 × 640 run of `'mock hides hints and feedback'` (Review Focus 2).
- [ ] **Step 2: Run the tests; they should fail.**
Run: `C:\dev\flutter\bin\flutter.bat test test/modules/mcq/learn test/review_fixes test/core/no_material_test.dart`
Expected: the no-Material test fails, and the semantics finders find nothing.
- [ ] **Step 3: Convert the screens.**
  - **Setup choices:** segmented buttons and chips become forui select groups or tabs.
  - **Footers:** the session's bottom bar becomes `AppPage.footer`.
  - **Grid and submit:** the grid sheet becomes a forui sheet, and the submit and pause dialogs become forui dialogs.
  - **Progress chart:** fl_chart lines and grid take their colours from `context.colours`.
- [ ] **Step 4: Run the whole suite and the analyzer.** Expected: all pass, clean.
- [ ] **Step 5: Render screenshots 04–12 and 15–18** in all three themes, and look at each one.
- [ ] **Step 6: Commit.** `feat: forui sessions, setup and progress screens`

---

### Task 4: Settings, bank source, reports and toasts

**Files:**
- Modify: `lib/modules/mcq/learn/mcq_settings_screen.dart` (incl. `ReportsScreen`), `bank_source_settings.dart`, `lib/main.dart`, `lib/core/app.dart` (replace `appMessengerKey`)
- Test: `test/core/settings_test.dart`, `themes_test.dart` (settings screen), `test/modules/mcq/data/bank_updater_test.dart` if it touches messages; `no_material_test.dart`

**Interfaces:**
- Produces: `void showAppToast(String message)` in `lib/core/app.dart`. It works from outside the widget tree, using a `GlobalKey` on the app's navigator or toaster context. It replaces `appMessengerKey` and every `ScaffoldMessenger…showSnackBar`.

- [ ] **Step 1: Write the failing test** `'launch update message shows as a toast'`. It pumps `LectricalApp`, calls `showAppToast('Banks updated')` outside any build, settles, and expects `find.text('Banks updated')`. Covers Review Focus 4. Remove these files from `stillMaterial`.
- [ ] **Step 2: Run it; it should fail.** Expected: `showAppToast` is undefined.
- [ ] **Step 3: Convert the screens.** Use `FTileGroup` sections with switch and select tiles, forui text fields for the repo URL and branch, and forui dialogs. Replace all SnackBars with `showAppToast`, or with forui's in-tree toast where a context exists.
- [ ] **Step 4: Run the whole suite and the analyzer.** Expected: all pass, clean.
- [ ] **Step 5: Commit.** `feat: forui settings screens and toasts`

---

### Task 5: Author area

**Files:**
- Modify: `lib/modules/mcq/author/author_shell.dart`, `bank_tree.dart`, `question_list.dart`, `question_editor.dart`, `phone_preview.dart`, `tests_editor.dart`, `bank_settings_screen.dart`, `publish_screens.dart`, `csv_import.dart`, `image_import.dart`
- Test: `test/modules/mcq/author/author_screen_test.dart`, `test/review_fixes/editor_test.dart`, `c1_c3_test.dart`, `important_test.dart` (finders); `no_material_test.dart`

**Interfaces:**
- Consumes: `AppPage`, `showAppToast`, `context.colours`, `isDesktopPlatform`.
- Produces: no new shared names.

- [ ] **Step 1: Write the failing tests.**
  - `'dialogs close on Escape and confirm on Enter'`: open the delete-question dialog. Escape closes it with nothing deleted. Opened again, Enter deletes. This covers Review Focus 5.
  - Remove these files from `stillMaterial`.
  - Keep `editor_test.dart`'s typing-during-autosave tests unchanged except for their finders (Review Focus 3).
- [ ] **Step 2: Run them; they should fail.**
Run: `C:\dev\flutter\bin\flutter.bat test test/modules/mcq/author test/review_fixes test/core/no_material_test.dart`
Expected: the no-Material test fails; the Escape test fails on the old dialog.
- [ ] **Step 3: Check multi-line text.** Use `read_package_uris` on `package:forui/src/widgets/text_field/text_field.dart` to see whether `FTextField` takes `maxLines` / `minLines`.
  - If it does, use it for the question, hint and explanation fields.
  - If not, keep a Material `TextField` for those fields only, styled from `context.colours`. Add `question_editor.dart` to a permanent `allowedMaterial` list in `no_material_test.dart`, with a comment saying why.
- [ ] **Step 4: Convert the Author area.**
  - **Panels:** `FSidebar` or `FTileGroup` for the bank tree, `FItem` rows for the question list, `FCard` panels for the editor.
  - **Menus and choices:** `FSelect` for dropdowns, `FPopoverMenu` for the overflow menus.
  - **Dialogs:** forui dialogs.
  - **Unchanged:** the drop target (desktop_drop) and the bank colour swatches.
- [ ] **Step 5: Run the whole suite and the analyzer.** Expected: all pass, clean.
- [ ] **Step 6: Render screenshots 20–24** in all three themes, and look at each one.
- [ ] **Step 7: Commit.** `feat: forui Author area`

---

### Task 6: Clean-up and docs

**Files:**
- Modify: `test/core/no_material_test.dart` (`stillMaterial` must be empty), `AGENTS.md`, `lib/core/app.dart` (comments)

- [ ] **Step 1: Empty `stillMaterial` and run the test.** Expected: pass. If it fails, a file was missed; convert it before going on.
- [ ] **Step 2: Update `AGENTS.md` Rules.**
  - Replace the Material import rule with: build UI with forui (`package:forui/forui.dart`) and read colours with `context.colours`.
  - Material comes from `package:material_ui/material_ui.dart` and is only for app plumbing and the packages that need it.
- [ ] **Step 3: Run the whole suite, the analyzer and the full screenshot set** in all three themes.
- [ ] **Step 4: Commit.** `chore: finish forui move, update AGENTS.md`
