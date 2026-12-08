# Author colours Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Separate the areas of the Author screens with column shades and tinted group boxes.

**Architecture:** `palette.dart` gains the four group colours and works out washes and shades
from each theme. One `AreaBox` widget draws a tinted group; screens never mix their own tints.

**Tech Stack:** Flutter, forui.

**Spec:** `docs/superpowers/specs/2026-12-08-author-colours-design.md`

## Global Constraints

- UK English; corners from `corners`; no Material widgets; failing test first.
- Text at least 4.5:1 and icons at least 3:1 on every wash and shade, in every theme.
- Green, red, amber and blue stay for right, wrong, flag and hint.
- Commit only when the owner asks.

## Review Focus

- Red "not enough questions" and shares warnings inside a box stay readable (themes test).
- A selected bank, section or question stays visible on a shaded column (themes test).
- Fields, dropdowns and the token field inside a box keep a solid fill (area box test).
- A narrow window, where the phone preview is hidden, still lays out (existing author tests).
- Long explanation previews and image rows stay full width inside a box (check on screen).

---

### Task 1: Colours

**Files:** `lib/core/palette.dart`, `lib/core/themes.dart`, `lib/core/aura.dart`, `test/core/themes_test.dart`

**Produces:** `enum Area { violet, pink, coral, slate }`; on `AppPalette`: `Color area(Area)`,
`Color wash(Area)`, `Color get deepShade`, `Color get midShade`, `Color picked(Color surface)`.

- [ ] Failing tests: text colours on every wash, shade and picked row; hues apart.
- [ ] Implement; make the tweakcn text colours readable on the new surfaces; fix Aura by hand.

### Task 2: AreaBox

**Files:** `lib/core/widgets/area_box.dart`, `test/core/area_box_test.dart`

**Produces:** `AreaBox({required Area area, String? title, required List<Widget> children})`.

- [ ] Failing test: wash, border, heading, and a solid fill on a text field inside.
- [ ] Implement.

### Task 3: Main Author screen

**Files:** `author_shell.dart`, `bank_tree.dart`, `question_list.dart`, `question_editor.dart`,
`test/modules/mcq/author/author_screen_test.dart`

- [ ] Failing test: columns keyed `pane-banks`, `pane-questions`, `pane-preview` have their shades;
  the editor has four boxes in the order violet, pink, coral, slate.
- [ ] Implement.

### Task 4: Other Author screens

**Files:** `bank_settings_screen.dart`, `shares_settings.dart`, `tags_settings.dart`,
`tests_editor.dart`, `coverage_screen.dart`, `publish_screens.dart`

- [ ] Failing test: bank settings has boxes violet, coral, slate; neighbouring papers differ.
- [ ] Implement.

### Task 5: Rule and checks

- [ ] Add the rule to `AGENTS.md`; run the analyser and `flutter test`.
