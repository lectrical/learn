# Further learning Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** questions carry a list of further learning links (video, website), shown after the reference and explanation, closed until tapped, and written in the Author editor.

**Architecture:** a `FurtherLink` model in `bank_format` (parsed, checked, written), copied into each session's `QuestionSnapshot`, shown by `ExplanationPanel`, opened outside the app through a replaceable `linkOpenerProvider` that only opens safe https links.

**Tech Stack:** Dart 3.14, Flutter 3.50.1, forui 0.28, Riverpod 3, `url_launcher` (new).

**Spec:** `docs/superpowers/specs/2026-12-04-further-learning-design.md`

## Global Constraints

- UK English everywhere (on screen, comments, test names, commit messages).
- forui widgets only; Material only from `package:material_ui/material_ui.dart`; corners from `corners`/`cornerRadius`; colours from `context.colours`.
- A link is safe only if: `https`, a host, no user info (no `user:pass@`). Checked when read and before opening.
- Write the failing test first, then the code. Format only changed lines (`dart format -l 120` rewrites others).
- Never run two `flutter test` commands at once; the whole suite takes about 7 minutes.

## Review Focus

1. A link with `http://`, `javascript:`, `file:`, `intent:` or `https://user:pass@host` is refused by the checks and never opened, even if it reaches a snapshot.
2. A question with no links shows no Further learning row at all (not "Further learning (0)").
3. Long titles and long addresses wrap on a 320 px phone without overflow.
4. A link that fails to open (no browser) doesn't crash: it's ignored quietly or shows a short message.
5. Editing a question that has links and saving it without touching them keeps them, in order.

---

### Task 1: The format

**Files:**
- Modify: `packages/bank_format/lib/src/models.dart`, `parser.dart`, `validator.dart`, `writer.dart`
- Modify fixture: `packages/bank_format/test/fixtures/good_repo/banks/bs7671/sections/part-4-ads.yaml` (q-7f3a2c9e gets a video and a website link)
- Test: `packages/bank_format/test/parser_test.dart`, `validator_test.dart`, `writer_test.dart`

**Interfaces — produces:**
- `const linkTypes = ['video', 'website'];`
- `class FurtherLink { const FurtherLink({required String type, required String title, required String url}); }` with `==`, `hashCode`, `toJson()` → `{'type','title','url'}`, `factory FurtherLink.fromJson(Map<String, Object?>)`.
- `Question.further` (`List<FurtherLink>`, default `const []`), in the constructor, `copyWith`, `==` and `hashCode`.
- `bool isSafeLink(String url)` in `validator.dart`: `Uri.tryParse`, scheme `https`, non-empty host, empty `userInfo`.
- `questionProblems(q)` adds, per link n (1-based): `'Link n: unknown type "x" (video or website)'`, `'Link n: title is empty'`, `'Link n: address is empty'`, `'Link n: address must start with https:// and have no user name or password'`.

- [ ] **Step 1: Failing tests**
  - parser: the fixture's q-7f3a2c9e has `further` equal to the two links, in order; a question without `further` has `[]`; a `further` that isn't a list, or an item that isn't a map, gives an empty list for that item plus an issue.
  - validator: each problem above, one test each; `isSafeLink` true for `https://www.youtube.com/watch?v=x`, false for `http://a.com`, `javascript:alert(1)`, `https://user:pass@a.com`, `https://`, `file:///c:/x`, `''`.
  - writer: a question with two links writes
    ```yaml
        further:
          - type: video
            title: ...
            url: https://...
    ```
    after `reference` and before `difficulty`, and parsing the written text gives the same question.
- [ ] **Step 2:** `cd packages/bank_format; dart test` → the new tests fail.
- [ ] **Step 3:** Implement. Writer quotes values with the existing `_inline`.
- [ ] **Step 4:** `dart test` → all pass; `dart analyze` clean. Run the app's `flutter test test/modules/mcq` too, since the fixture changed (fix counts or hashes the new links change, and ledger it).
- [ ] **Step 5:** Commit `feat(bank_format): further learning links on questions`.

### Task 2: Snapshot

**Files:** `lib/modules/mcq/engine/snapshot.dart`; test `test/modules/mcq/engine/snapshot_test.dart`

**Interfaces — produces:** `QuestionSnapshot.further` (`List<FurtherLink>`, default `const []`), in `toJson` (`'further': [..]`), `fromJson` (missing key → `[]`), `==` (`listEquals`) and `hashCode`; `snapshotOf` copies `q.further`.

- [ ] **Step 1:** Failing tests: q-7f3a2c9e's snapshot has the two links; json round trip keeps them; json without `further` reads as `[]`.
- [ ] **Step 2:** Run → fail. **Step 3:** Implement. **Step 4:** Run → pass.
- [ ] **Step 5:** Commit `feat: sessions keep a question's further learning links`.

### Task 3: Opening links

**Files:**
- Create: `lib/core/links.dart`; test `test/core/links_test.dart`
- Modify: `pubspec.yaml` (`url_launcher`), `android/app/src/main/AndroidManifest.xml` (a `<queries>` intent for `android.intent.action.VIEW` with `<data android:scheme="https" />`)
- Modify: `test/helpers/app_harness.dart` (override the opener with one that records what was opened: `final opened = <Uri>[];`)

**Interfaces — produces:**
- `typedef LinkOpener = Future<bool> Function(Uri uri);`
- `final linkOpenerProvider = Provider<LinkOpener>((ref) => (uri) => launchUrl(uri, mode: LaunchMode.externalApplication));`
- `Future<void> openFurtherLink(WidgetRef ref, String url)`: does nothing unless `isSafeLink(url)`; a `false` result or an exception is swallowed (nothing crashes, nothing shown).
- `String siteName(String url)`: the host without a leading `www.` (`https://www.youtube.com/x` → `youtube.com`).

- [ ] **Step 1:** Failing tests: `openFurtherLink` passes a safe link to the opener; refuses each unsafe example from Task 1 (opener not called); an opener that throws or returns false doesn't throw. `siteName` examples.
- [ ] **Step 2:** Run → fail. **Step 3:** `flutter pub add url_launcher`; implement. **Step 4:** Run → pass; `flutter analyze` clean.
- [ ] **Step 5:** Commit `feat: open further learning links safely, outside the app`.

### Task 4: The answer box

**Files:**
- Modify: `lib/modules/mcq/learn/widgets/panels.dart` (`ExplanationPanel` gains `List<FurtherLink> further = const []`), `session_screen.dart`, `results_screen.dart`, `lib/modules/mcq/author/phone_preview.dart` (pass `further`)
- Test: create `test/modules/mcq/learn/explanation_panel_test.dart`; `test/core/accessibility_test.dart` (the review screen with q1 now shows the closed row; add a check with it opened if a screen entry can do that, else the panel test runs `meetsGuideline` for tap targets and labels)

**Interfaces — consumes:** `FurtherLink`, `QuestionSnapshot.further`, `openFurtherLink`, `siteName`.

Order inside the box: "Well done"/"Not quite" → reference (book icon) → explanation → Further learning.

- [ ] **Step 1: Failing tests** (`explanation_panel_test.dart`):
  - the reference comes before the explanation (compare `tester.getTopLeft` of the two texts);
  - with links: "Further learning (2)" shows, titles hidden; tapping it shows both titles with `youtube.com` and the other site's name; tapping it again hides them;
  - tapping a link opens its address (the harness's `opened` list);
  - no links → no "Further learning" text;
  - icons: video `FLucideIcons.youtube` (or `play` if missing), website `FLucideIcons.globe`; each link's semantics label is "title, video, youtube.com" (type in words);
  - 320 px wide with a 200-character title and a long address: no overflow.
- [ ] **Step 2:** Run → fail. **Step 3:** Implement with a stateful toggle row (a forui tappable with a chevron; at least 48 px high) and one row per link. **Step 4:** Run, then `flutter test test/core test/modules/mcq/learn` → pass.
- [ ] **Step 5:** Commit `feat: further learning in the answer box, after the reg and the explanation`.

### Task 5: Author editor

**Files:** `lib/modules/mcq/author/question_editor.dart`; test `test/modules/mcq/author/author_screen_test.dart`

**Interfaces — consumes:** `FurtherLink`, `linkTypes`, `questionProblems` (problems show like other problems; an unsafe address stops the save like other problems).

A **Further learning** part under Reference: each link a row with type pills (Video / Website), Title and Address fields, Move up, Move down and Remove buttons; an "Add link" button. `_draft()` includes the links; loading a question fills them.

- [ ] **Step 1: Failing tests:** add a link (Video, title, https address), save → the saved question has it and the section file contains `further:`; an `http://` address shows the problem and isn't saved; opening a question with two links and saving without changes keeps both in order; Move up swaps them; Remove deletes one; the phone preview shows "Further learning (1)" after answering.
- [ ] **Step 2:** Run → fail. **Step 3:** Implement. **Step 4:** Run → pass.
- [ ] **Step 5:** Commit `feat(author): write further learning links in the question editor`.

### Task 6: Banks repo and notes

**Files:** in `C:\Users\portal\Documents\Lectrical\question-banks` on a new branch `further-learning` from `main` (leave the local `tags` branch alone): `schema/section.schema.json` (a `further` array of `{type: enum [video, website], title: nonEmpty, url: string pattern ^https://}`, `additionalProperties: false`), its `AGENTS.md` (the field, https only, own words not the IET's text). In this repo: `AGENTS.md` (one line under Tags or Rules: links only through `openFurtherLink`).

- [ ] **Step 1:** Make the changes; check the schema against a sample with `uvx check-jsonschema` if available, else note it.
- [ ] **Step 2:** Commit in each repo. Do not push either.

### Final

- [ ] Whole suite: `flutter test` (and `dart test` in `packages/bank_format`), `flutter analyze` → all pass.
- [ ] Fresh review (opus) of `main...further-learning`, then one fix pass with RED→GREEN tests.
