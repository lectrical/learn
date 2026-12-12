# Where to look Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Train learners to read a question for its key words and pick the right chapter and section of
BS 7671 before answering, with "How to find it" feedback, a layout guide, an exam-like mock and overlap scores.

**Architecture:** `bank_format` learns where a question sits (`placeOf`) and three new optional bank fields
(`find` on questions; `book` and `guide` in `bank.yaml`; `order`/`mixFrom` on tests). A pure engine file
picks the place choices; they are frozen into the session snapshot. The session screen gains steps before the
answers; every figure about picks comes through `AnswerLog`.

**Tech Stack:** Flutter, forui, Riverpod, go_router, Drift, `package:yaml`; Dart tests (`dart test`,
`flutter test`).

**Spec:** `docs/superpowers/specs/2026-12-12-where-to-look-design.md`

## Global Constraints

- forui widgets only; `AppPage`, `AppCard`, `AreaBox`, `confirmDialog`/`textDialog`; Material only from
  `package:material_ui/material_ui.dart`. `test/core/no_material_test.dart` must stay green.
- Colours from `context.colours`; right green, wrong red, flags amber, hints blue; colour never the only clue.
- Corners from `corners` / `cornerRadius` (4 px); never `BorderRadius.circular(...)`.
- Every new learner screen listed in `test/core/accessibility_test.dart`; popups close by tap outside, back
  and swipe (`test/core/popups_test.dart`).
- UK English everywhere, including test names and commit messages.
- Write the failing test first. Drift is the only code generation
  (`dart run build_runner build --delete-conflicting-outputs`).
- Nothing from `reference-materials/` is committed; tests use made-up text.
- Mock tests never show the drill, the hint ladder or any section label.
- Commits as `lectrical <14344693+lectrical@users.noreply.github.com>`, ending
  `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. Commit by path; leave the owner's uncommitted
  `practice_setup_screen.dart` / `practice_setup_test.dart` changes alone unless a task needs that file (then
  ask first).

## Review Focus

1. **Saving in the Author area must keep the new fields.** Editing a bank's title, topics or sections rewrites
   `bank.yaml`; editing a question rewrites its section file. `book`, `guide`, `find`, `order` and `mixFrom`
   must survive every save (tests in Tasks 2, 3 and 4).
2. **Sessions started before this release, and old snapshots,** load with no place, no choices and
   `hintSteps` 0, and the screen behaves exactly as today (test in Tasks 6 and 7).
3. **A question whose reference can't be read, or a bank with no `book`,** never shows an empty or
   one-choice step; it goes straight to the answers (tests in Tasks 5 and 9).
4. **Pausing mid-step and resuming** shows the same choices and remembers a pick already made; answering is
   blocked until the steps are done (test in Task 9).
5. **Key words with different case or punctuation** ("RCD" in keys, "RCD's" or "rcd" in the question) still
   validate and highlight (tests in Tasks 3 and 9).

---

### Task 1: Where a question sits (`placeOf`)

**Files:**
- Create: `packages/bank_format/lib/src/places.dart`
- Modify: `packages/bank_format/lib/bank_format.dart` (export it)
- Test: `packages/bank_format/test/places_test.dart`

**Interfaces:**
- Produces:
  - `class Place { const Place({required String part, String? chapter, String? section}); final String part; final String? chapter; final String? section; String get deepest; }`
    (`deepest` = section ?? chapter ?? part) with `==`/`hashCode`.
  - `Place? placeOf(String? reference)` — first regulation (three digits then dotted parts), else
    `Table NN.N`, else `Section NNN`, else `Chapter NN`; anything else (appendix tables like `Table 4D1A`,
    `Part 2`, other documents only) → null. Parts split on `;`; a part naming only another document is skipped.
  - `Place? placeFromId(String id)` — `"4"`, `"41"`, `"411"`, `"701"`.
  - Rule for three-digit numbers `abc`: part `a`, chapter `ab`, section `abc`; but when `a == '7'`, chapter
    `abc` and section null.

- [ ] **Step 1: Write the failing tests** (`places_test.dart`)

```dart
test('a regulation gives its part, chapter and section', () {
  expect(placeOf('BS 7671 Reg 411.3.3'), const Place(part: '4', chapter: '41', section: '411'));
});
test('a chapter table gives its chapter', () {
  expect(placeOf('BS 7671 Table 41.1 (note) and Reg 411.5'), const Place(part: '4', chapter: '41', section: '411'));
  expect(placeOf('BS 7671 Table 54.7'), const Place(part: '5', chapter: '54'));
});
test('a section or chapter on its own', () {
  expect(placeOf('BS 7671 Section 537'), const Place(part: '5', chapter: '53', section: '537'));
  expect(placeOf('BS 7671 Chapter 46 and Section 537'), const Place(part: '4', chapter: '46'));
});
test('Part 7 sections stand in as chapters', () {
  expect(placeOf('BS 7671 Reg 701.411.3.3'), const Place(part: '7', chapter: '701'));
});
test('a reference it cannot place gives null', () {
  for (final r in [null, '', 'BS 7671 Appendix 4, Table 4D1A', 'BS 7671 Part 2 (Definitions)', 'IET Guidance Note 3 and On-Site Guide']) {
    expect(placeOf(r), isNull, reason: r);
  }
});
test('another document first, then the book', () {
  expect(placeOf('ESQCR 2002 Reg 24(1); BS 7671 Section 542'), const Place(part: '5', chapter: '54', section: '542'));
});
test('ids name places too', () {
  expect(placeFromId('43'), const Place(part: '4', chapter: '43'));
  expect(placeFromId('533'), const Place(part: '5', chapter: '53', section: '533'));
  expect(placeFromId('x'), isNull);
});
```

Note: `Table 41.1 (note) and Reg 411.5` places at 411 because a regulation wins over a table anywhere in the
same part. Pin that order in the implementation (regulation, then table, then section, then chapter).

- [ ] **Step 2: Run** `cd packages/bank_format; dart test test/places_test.dart` — Expected: FAIL (no `placeOf`).
- [ ] **Step 3: Implement** in `places.dart`. Reuse the book-name pattern and regulation regex from
  `packages/reference_books/lib/src/references.dart` (copy them; `bank_format` must not depend on
  `reference_books`).
- [ ] **Step 4: Run** the same command — Expected: PASS. Also run the whole suite: `dart test`.
- [ ] **Step 5: Commit** `feat: work out where a question sits in the book`

### Task 2: The book outline and guide in `bank.yaml`

**Files:**
- Modify: `packages/bank_format/lib/src/models.dart`, `parser.dart`, `validator.dart`, `writer.dart`
- Modify: `lib/modules/mcq/author/bank_editor.dart` (`_writeBankYaml` passes `book` and `guide` through)
- Test: `packages/bank_format/test/book_test.dart`, `test/modules/mcq/author/bank_editor_test.dart`

**Interfaces:**
- Consumes: `placeFromId` (Task 1).
- Produces:
  - `class BookEntry { const BookEntry({required String id, required String title, List<String> confusedWith = const [], List<BookEntry> children = const []}); }`
  - `class GuideRule { const GuideRule({required String title, required String text, List<String> places = const []}); }`
  - `Bank.book` (`List<BookEntry>`, default `[]`), `Bank.guide` (`List<GuideRule>`, default `[]`).
  - `Bank.bookEntry(String id) → BookEntry?` (searches all levels).
  - `writeBankYaml(..., {List<BookEntry> book = const [], List<GuideRule> guide = const []})`, written after
    `skills` and before `sections`; ids always quoted (`id: "41"`), `confusedWith` as a flow list.

- [ ] **Step 1: Write failing tests** in `book_test.dart` using the fixture helpers in `test/helpers.dart`:
  - `'reads the book outline and its confusions'`: a `bank.yaml` with Part 4 → Chapter 43 → Section 433
    (`confusedWith: ["533"]`) parses to `bank.bookEntry('433')!.confusedWith == ['533']`.
  - `'reads guide rules'`: title, text, `places == ['4', '5']`.
  - `'writing then reading keeps book and guide'`: round trip through `writeBankYaml` and the parser gives equal
    lists.
  - `'a bank without book or guide reads as before'`: both empty, no issues.
  - Validator: `'duplicate book ids are an issue'`; `'a book id that is not a place is an issue'`
    (`id: "4x"`); `'confusedWith must name a place in the outline'`; `'guide places must be places'`.
- [ ] **Step 2: Add to `bank_editor_test.dart`** `'saving bank details keeps the book outline and guide'`:
  load a bank with both, call `saveMeta`, reload, expect both unchanged.
- [ ] **Step 3: Run** `cd packages/bank_format; dart test test/book_test.dart` and
  `flutter test test/modules/mcq/author/bank_editor_test.dart` — Expected: FAIL.
- [ ] **Step 4: Implement** models, parser (as `_tagList` does for topics, reporting issues with `_issue`),
  validator checks, writer, and the `_writeBankYaml` pass-through.
- [ ] **Step 5: Run** both commands, then `dart test` in `packages/bank_format` — Expected: PASS.
- [ ] **Step 6: Commit** `feat: book outline and guide in bank.yaml`

### Task 3: The `find` note on a question

**Files:**
- Modify: `packages/bank_format/lib/src/models.dart`, `parser.dart`, `validator.dart`, `writer.dart`
- Test: `packages/bank_format/test/find_test.dart`

**Interfaces:**
- Consumes: `placeOf`, `placeFromId` (Task 1).
- Produces:
  - `class FindNote { const FindNote({this.keys = const [], this.why, this.notHere, this.notHereWhy, this.index, this.place}); final List<String> keys; final String? why, notHere, notHereWhy, index, place; Map<String, Object?> toJson(); factory FindNote.fromJson(Map<String, Object?>); }`
  - `Question.find` (`FindNote?`), in `copyWith` as `FindNote? Function()? find`.
  - `Place? placeOfQuestion(Question q)` in `places.dart`: `q.find?.place` via `placeFromId`, else
    `placeOf(q.reference)`.
  - `bool containsKey(String text, String key)` in `places.dart`: case-insensitive, ignores punctuation and
    a trailing `'s`, matches whole words.
  - Writer writes `find:` after `reference`, keys as a flow list, only non-empty fields.

- [ ] **Step 1: Write failing tests** (`find_test.dart`):
  - `'reads a find note'` with all six fields.
  - `'writing then reading keeps the find note'`.
  - `'a key word not in the question is an issue'` → issue text contains `Key word not in the question: "sauna"`.
  - `'key words match whatever the case and punctuation'`: question `"Which RCD's rating…"`, keys
    `['rcd', 'Rating']` → no issue; `containsKey('mobile equipment, outdoors', 'Mobile Equipment')` is true;
    `containsKey('outdoorsy', 'outdoors')` is false.
  - `'notHere must be a place'` (`notHere: "5x3"` → issue); `'find.place overrides the reference'`
    (`placeOfQuestion` gives 533 when reference says 433 and `find.place: "533"`).
  - `'a question without find reads as before'`.
- [ ] **Step 2: Run** `cd packages/bank_format; dart test test/find_test.dart` — Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `dart test` — Expected: PASS. Then `flutter test test/modules/mcq/author/bank_editor_test.dart`
  to confirm `saveQuestion` keeps `find` (add `'saving a question keeps its find note'` if not already covered
  by the writer round trip).
- [ ] **Step 5: Commit** `feat: find notes on questions`

### Task 4: Mock tests that run like the real exam

**Files:**
- Modify: `packages/bank_format/lib/src/models.dart`, `parser.dart`, `validator.dart`, `writer.dart`
- Create: `lib/modules/mcq/engine/exam_order.dart`
- Modify: `lib/modules/mcq/learn/mock_setup_screen.dart`, `lib/modules/mcq/author/tests_editor.dart`
- Test: `packages/bank_format/test/parser_test.dart`, `test/modules/mcq/engine/exam_order_test.dart`

**Interfaces:**
- Produces:
  - `enum TestOrder { random, exam }`; `TestTemplate.order` (default `random`), `TestTemplate.mixFrom` (`String?`).
    YAML: `order: exam`, `mixFrom: lo4`. Validator: `mixFrom` must be one of the test's sections; `order: exam`
    without `mixFrom` is an issue.
  - `List<Picked> examOrder(Bank bank, List<Picked> picked, String mixFrom, Random rng)` — questions whose
    `Picked.sectionId` comes before `mixFrom` in `bank.flatSections` keep book order (section order, then file
    order); the rest follow, shuffled together.
  - Tests editor: an **Order** choice (Random / Like the exam) and a **Mixed from** section picker.

- [ ] **Step 1: Write failing tests**:
  - parser: `'reads exam order'`, `'writes exam order'` (round trip), `'mixFrom must be one of the test sections'`.
  - `exam_order_test.dart`: `'sections before mixFrom stay in book order'`; `'from mixFrom on, sections are mixed'`
    (with a seeded `Random(1)`, the tail contains questions of lo4 and lo5 interleaved, and the same set as given);
    `'nothing is lost or repeated'`.
- [ ] **Step 2: Run** `dart test` (bank_format) and `flutter test test/modules/mcq/engine/exam_order_test.dart` — FAIL.
- [ ] **Step 3: Implement**; in `mock_setup_screen.dart` `_startTemplate`, apply `examOrder` when
  `t.order == TestOrder.exam`. Tests editor saves both fields.
- [ ] **Step 4: Add to `test/modules/mcq/learn/mock_flow_test.dart`** `'an exam-order mock starts in book order'`
  and run it with the two above — PASS.
- [ ] **Step 5: Commit** `feat: mock tests in exam order`

### Task 5: Picking the place choices

**Files:**
- Create: `lib/modules/mcq/engine/place_choices.dart`
- Test: `test/modules/mcq/engine/place_choices_test.dart`

**Interfaces:**
- Consumes: `Place`, `placeOfQuestion`, `placeFromId`, `Bank.book`, `Bank.bookEntry`.
- Produces:
  - `enum PlaceDrill { off, chapter, chapterAndSection }`
  - `class PlaceStep { const PlaceStep(this.correct, this.choices); final String correct; final List<String> choices; }` with `toJson`/`fromJson`.
  - `Set<String> knownPlaces(Bank bank)` — the chapters and sections of every question's place, plus every
    outline id.
  - `Set<String> confusionsOf(Bank bank, String id)` — both directions.
  - `bool samePlace(String a, String b)` — true when one id starts with the other (`'43'` and `'433'`).
  - `PlaceStep? chapterStep(Bank bank, Place place, Random rng)` — up to 4 choices: correct chapter; then the
    chapters of every confusion of the place's chapter and section; then other known chapters of the same Part
    (nearest number first); then of the neighbouring Parts. Shuffled. Null if fewer than 2 choices.
  - `PlaceStep? sectionStep(Bank bank, Place place, Random rng)` — null when `place.section` is null; else the
    correct section, confused sections, other known sections of the same chapter, then of neighbouring chapters;
    up to 4, shuffled; null if fewer than 2.
  - `String placeLabel(Bank bank, String id)` — `"Part 4 · Protection for safety"`, `"Chapter 43 · Protection against overcurrent"`,
    `"Section 533"` (title added when the outline has one), Part 7 ids as `"Section 701 · …"`.

- [ ] **Step 1: Write failing tests** with a made-up bank (questions at 411, 433, 434, 523, 533, 537, 461, 701):
  - `'chapter choices put the confused chapter first'`: `433` confused with `533` → choices contain `'43'` and `'53'`.
  - `'without an outline, wrong chapters come from the same Part'`: choices for 411 ⊂ {41, 43, 46, 52, 53}, contain 41, and every other is a known chapter.
  - `'section choices include confused sections from other chapters'`: 433 → contains `'533'`.
  - `'no section step when the place has no section'` (Chapter 46 only; and 701).
  - `'too few places gives no step'`: bank with one chapter → `chapterStep` null.
  - `'choices are never repeated and always include the right one'`, looped over 50 seeds.
  - `'samePlace matches across levels'`; `'placeLabel uses the outline title'`.
- [ ] **Step 2: Run** `flutter test test/modules/mcq/engine/place_choices_test.dart` — FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** — PASS.
- [ ] **Step 5: Commit** `feat: pick chapter and section choices`

### Task 6: Snapshot, database and repository

**Files:**
- Modify: `lib/modules/mcq/engine/snapshot.dart`, `lib/modules/mcq/data/progress_db.dart` (+ regenerate
  `progress_db.g.dart`), `lib/modules/mcq/data/session_repository.dart`, `lib/modules/mcq/learn/start_session.dart`
- Test: `test/modules/mcq/engine/snapshot_test.dart`, `test/modules/mcq/data/progress_db_test.dart`,
  `test/modules/mcq/data/session_repository_test.dart`

**Interfaces:**
- Consumes: Task 5's `PlaceDrill`, `PlaceStep`, `chapterStep`, `sectionStep`; `placeOfQuestion`; `FindNote`.
- Produces:
  - `QuestionSnapshot` gains `place` (`String?`, the deepest id), `find` (`FindNote?`), `chapterStep`,
    `sectionStep` (`PlaceStep?`); all optional in JSON, so old snapshots read with nulls.
  - `snapshotOf(String bankId, Question q, Random random, {bool shuffle = false, Bank? bank, PlaceDrill drill = PlaceDrill.off})` —
    steps filled only when `bank != null` and drill isn't off (sections only for `chapterAndSection`).
  - Schema version 3: `SessionItems.keysChecked` (bool, default false), `chapterChoice`, `sectionChoice`
    (text, nullable), `hintSteps` (int, default 0), added with `_addColumn` under `if (from < 3)`.
    Correctness is worked out from the snapshot, not stored.
  - `SessionRepository.start(..., Bank? bank, PlaceDrill drill = PlaceDrill.off)`.
  - `Future<void> checkKeys(String itemId)`, `Future<void> pickChapter(String itemId, String id)`,
    `Future<void> pickSection(String itemId, String id)` (each a no-op once set),
    `Future<void> useHintStep(String itemId)` (adds one to `hintSteps`, sets `hintUsed`).
  - `startSession(..., PlaceDrill drill = PlaceDrill.off)` passes the bank and drill through; mock mode always
    passes `off`.

- [ ] **Step 1: Write failing tests**:
  - snapshot: `'an old snapshot reads with no place or steps'` (JSON without the new keys);
    `'steps are saved and read back'`; `'no steps when the drill is off'`; `'a mock snapshot has no steps'`.
  - progress_db: `'upgrading from version 2 adds the place columns'` (follow the existing v1→v2 upgrade test).
  - repository: `'picking a chapter is kept and cannot change'`; `'hint steps count up and mark the hint used'`;
    `'a session started with the drill freezes its choices'` (load twice, same choices).
- [ ] **Step 2: Run** the three test files — FAIL.
- [ ] **Step 3: Implement**, then run `dart run build_runner build --delete-conflicting-outputs`.
- [ ] **Step 4: Run** the three files and `flutter test test/modules/mcq` — PASS.
- [ ] **Step 5: Commit** `feat: keep place choices and picks with each session question`

### Task 7: Picks in the answer log

**Files:**
- Modify: `lib/modules/mcq/data/answer_log.dart`
- Create: `lib/modules/mcq/data/place_scores.dart`
- Test: `test/modules/mcq/data/answer_log_test.dart`, `test/modules/mcq/data/place_scores_test.dart`

**Interfaces:**
- Consumes: Task 6 columns and snapshot fields; `samePlace`, `confusionsOf`.
- Produces:
  - `class PlacePick { const PlacePick({required this.chosen, required this.correct, required this.offered}); bool get right => chosen == correct; }`
  - `LoggedAnswer.chapterPick`, `LoggedAnswer.sectionPick` (`PlacePick?`); `LoggedAnswer.hintSteps` (`int`, default 0).
  - `class OverlapScore { final List<String> places; final int right; final int total; }` and
    `List<OverlapScore> overlapScores(Bank bank, AnswerLog log)` — one group per outline entry with
    `confusedWith` (`[entry.id, ...confusedWith]`, groups with the same set merged). A pick counts toward a
    group when its `correct` is `samePlace` as a member and its `offered` holds another member's `samePlace`.
    Weakest (lowest right/total) first; groups with no picks left out.
  - `class ChapterScore { final String chapter; final int right; final int total; }` and
    `List<ChapterScore> chapterScores(AnswerLog log)` — chapter picks by correct chapter, weakest first.

- [ ] **Step 1: Write failing tests**: `'a chapter pick is logged with the answer'`; `'old answers have no picks'`;
  `'overlap scores count picks where the twin was offered'` ("43 or 533": two picks, one right → 1 of 2);
  `'a pick where the twin was not offered does not count'`; `'chapter scores are weakest first'`.
- [ ] **Step 2: Run** both files — FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** — PASS.
- [ ] **Step 5: Commit** `feat: place picks in the answer log`

### Task 8: The "Where would you look?" practice option

**Files:**
- Modify: `lib/core/settings.dart`, `lib/modules/mcq/learn/widgets/practice_options.dart`,
  `lib/modules/mcq/learn/practice_setup_screen.dart` (pass `settings.placeDrill` to `startSession`)
- Test: `test/core/settings_test.dart` (or the existing settings test file), `test/modules/mcq/learn/practice_setup_test.dart`

**Interfaces:**
- Produces: `SettingsRepository.placeDrill` (`PlaceDrill`, default `off`, stored by name under `'placeDrill'`),
  `setPlaceDrill(PlaceDrill)`. Popup section **Where would you look?** with pills **Off**, **Chapter**,
  **Chapter and section**. `practiceOptionsText` adds `Where to look: chapter` / `…: chapter and section` when on.

Before touching `practice_setup_screen.dart` or its test, check `git status`: the owner has uncommitted changes
there. Ask the owner whether to commit them first.

- [ ] **Step 1: Write failing tests**: `'the drill is off by default and remembered'`; popup test
  `'choosing Chapter turns the drill on'`; `'the options line says where to look when on'`.
- [ ] **Step 2: Run** them — FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** — PASS; also `flutter test test/core/popups_test.dart`.
- [ ] **Step 5: Commit** `feat: Where would you look? practice option`

### Task 9: The steps before the answers

**Files:**
- Create: `lib/modules/mcq/learn/widgets/key_words_step.dart`, `lib/modules/mcq/learn/widgets/place_step.dart`
- Modify: `lib/modules/mcq/learn/session_screen.dart`
- Test: `test/modules/mcq/learn/place_steps_test.dart`, `test/core/accessibility_test.dart`

**Interfaces:**
- Consumes: Task 6 repository methods and snapshot fields; `placeLabel`; `containsKey`.
- Produces:
  - `KeyWordsStep({required String question, required List<String> keys, required bool checked, required VoidCallback onCheck, required VoidCallback onNext})`
    — the question as tappable words (each a 48×48-min target with a semantics label "Mark <word>"); **Check**
    shows the author's keys marked (underline plus hint-blue background, so colour isn't the only clue);
    **Next** continues. Not scored.
  - `PlaceStep` widget: `PlaceChoiceStep({required String heading, required PlaceStep step, required String? picked, required String Function(String) label, required ValueChanged<String> onPick, required VoidCallback onNext})` —
    heading "Which chapter?" / "Which section?"; four `AnswerCard`-like choices; after a pick, right (green,
    tick) or wrong (red, cross) and the right place marked; **Next**.
  - Session screen order per item: key words (only with `find.keys` and drill on) → chapter → section →
    answers. A step whose data is null is skipped. Answer cards don't show until the steps are done; the
    question grid and swiping still work.

- [ ] **Step 1: Write failing widget tests** (`place_steps_test.dart`, using the harness in the existing
  `practice_flow_test.dart`):
  - `'with the drill on, the chapter comes before the answers'`.
  - `'picking the wrong chapter shows the right one'`.
  - `'key words are checked before the chapter'`; `'key words match whatever the case'`.
  - `'a question with no place goes straight to the answers'`.
  - `'resuming after a pause keeps the choices and the pick'`.
  - `'a mock test never shows the steps'`.
- [ ] **Step 2: Add to `accessibility_test.dart`** screens `('practice key words', …)`,
  `('practice chapter step', …)`, `('practice section step', …)`, each starting a drill session.
- [ ] **Step 3: Run** `flutter test test/modules/mcq/learn/place_steps_test.dart test/core/accessibility_test.dart` — FAIL.
- [ ] **Step 4: Implement.**
- [ ] **Step 5: Run** them plus `flutter test test/core` — PASS.
- [ ] **Step 6: Commit** `feat: read the question and pick the place before answering`

### Task 10: The step-by-step "Where to look" hint

**Files:**
- Modify: `lib/modules/mcq/learn/widgets/panels.dart` (`HintPanel` → takes a list of steps), `session_screen.dart`
- Test: `test/modules/mcq/learn/panels_test.dart`, `test/modules/mcq/learn/practice_flow_test.dart`

**Interfaces:**
- Produces: `List<String> hintLadder(Bank bank, QuestionSnapshot s)` in `panels.dart` — Part label, chapter
  label, section label (when there is one), then `s.hint` (when there is one); just `[s.hint]` when there's no
  place. With the drill on, the ladder starts after the steps the learner has done (section, then hint).
  The button reads **Where to look** when the ladder has more than one step, else **Hint**; each tap calls
  `useHintStep` and shows `hintSteps` entries.

- [ ] **Step 1: Write failing tests**: `'each tap shows one more step'`; `'the last step is the author hint'`;
  `'a question with no place keeps a single hint'`; `'with the drill on, the ladder skips the part and chapter'`.
- [ ] **Step 2: Run** — FAIL. **Step 3: Implement.** **Step 4: Run** — PASS.
- [ ] **Step 5: Commit** `feat: step-by-step Where to look hint`

### Task 11: "How to find it" after answering

**Files:**
- Modify: `lib/modules/mcq/learn/widgets/panels.dart` (`ExplanationPanel` gains `find` and `placePath`),
  `session_screen.dart`, `lib/modules/mcq/learn/results_screen.dart` (review shows it too)
- Test: `test/modules/mcq/learn/panels_test.dart`, `test/modules/mcq/learn/results_feedback_test.dart`

**Interfaces:**
- Produces: `HowToFindIt({required FindNote? find, required String? placePath})` — heading **How to find it**,
  map icon, hint-blue `StatusBox`; lines "Key words: …" (italic), "Why <place>: …", "Not <notHere>: …",
  "In the index: …", each only when present. Without `find`, one line: the place path
  (`"Part 4 › Chapter 41 › Section 411"`). Nothing when neither. Shown under the reference, before the explanation.

- [ ] **Step 1: Write failing tests**: `'shows the find note in order'`; `'without a note shows the place path'`;
  `'shows nothing for a question with no place'`; review screen `'review shows How to find it'`.
- [ ] **Step 2: Run** — FAIL. **Step 3: Implement.** **Step 4: Run** plus accessibility test — PASS.
- [ ] **Step 5: Commit** `feat: How to find it after answering`

### Task 12: Book places as tags, and Hard to find

**Files:**
- Create: `lib/modules/mcq/tags/book_tags.dart`
- Modify: `lib/modules/mcq/tags/tag.dart` (`TagGroup.book`, add `BookTags()` to `tagSources`),
  `lib/modules/mcq/tags/stats_tags.dart`, the Practise screen's group headings if it lists groups by name
- Test: `test/modules/mcq/tags/book_tags_test.dart`, `test/modules/mcq/tags/stats_tags_test.dart`

**Interfaces:**
- Produces: `BookTags` — one tag per chapter with questions (`id: 'book-43'`, title from `placeLabel`), its
  sections as children (`'book-433'`); `TagGroup.book` shown as **In the book**. `StatsRule(id: 'hard-to-find', title: 'Hard to find')`:
  the latest answer with a chapter or section pick had a wrong pick.

- [ ] **Step 1: Write failing tests**: `'chapters with questions become tags with their sections'`;
  `'questions with no place are in no book tag'`; `'hard to find covers a wrong place last time'`;
  `'a right place last time is not hard to find'`; `tag_choices_test` still passes (choices never leave no questions).
- [ ] **Step 2: Run** — FAIL. **Step 3: Implement.** **Step 4: Run** `flutter test test/modules/mcq/tags` — PASS.
- [ ] **Step 5: Commit** `feat: practise by place in the book, and Hard to find`

### Task 13: "How the book is laid out" guide

**Files:**
- Create: `lib/modules/mcq/learn/guide_screen.dart`
- Modify: `lib/modules/mcq/mcq_module.dart` (route `/mcq/bank/:bankId/guide`),
  `lib/modules/mcq/learn/bank_screen.dart` (a **How the book is laid out** card, only when `bank.guide` isn't empty)
- Test: `test/modules/mcq/learn/guide_screen_test.dart`, `test/core/accessibility_test.dart`

**Interfaces:**
- Consumes: `Bank.guide`, `placeLabel`, `pickQuestions(..., only:)`, `startSession(..., drill:)`.
- Produces: `GuideScreen(bankId)` — one `AreaBox` per rule (title heading, text, the places as labels), and
  **Practise these** starting practice on questions whose place is `samePlace` as any of the rule's places,
  with the learner's drill setting, or `PlaceDrill.chapter` if it is off. Button disabled with
  "No questions here yet" when none match.

- [ ] **Step 1: Write failing tests**: `'lists each rule'`; `'Practise these starts practice on that rule's places with the drill on'`;
  `'a rule with no questions cannot be started'`; `'the bank screen shows the guide only when there is one'`.
- [ ] **Step 2: Add** `('guide', (h) async => '/mcq/bank/bs7671/guide')` to `accessibility_test.dart`, with a
  guide in the test bank.
- [ ] **Step 3: Run** — FAIL. **Step 4: Implement.** **Step 5: Run** — PASS.
- [ ] **Step 6: Commit** `feat: How the book is laid out guide`

### Task 14: Finding your way on the Progress screen

**Files:**
- Modify: `lib/modules/mcq/learn/progress_screen.dart`
- Test: `test/modules/mcq/learn/progress_screen_test.dart`

**Interfaces:**
- Consumes: `overlapScores`, `chapterScores` (Task 7), `placeLabel`.
- Produces: a **Finding your way** `AreaBox`, shown only when there are place picks: overlap rows
  ("43 or 533 · right 4 of 10"), then chapter rows ("Chapter 41 · right 7 of 9"), weakest first, each row
  tapping through to practise those places with the drill on.

- [ ] **Step 1: Write failing tests**: `'shows overlaps weakest first'`; `'hidden until the learner has picked a place'`;
  `'tapping an overlap starts practice on it'`.
- [ ] **Step 2: Run** — FAIL. **Step 3: Implement.** **Step 4: Run** plus accessibility test — PASS.
- [ ] **Step 5: Commit** `feat: Finding your way on the Progress screen`

### Task 15: Author area — find notes on a question

**Files:**
- Modify: `lib/modules/mcq/author/question_editor.dart`, `lib/modules/mcq/author/coverage_screen.dart`
- Test: `test/modules/mcq/author/author_screen_test.dart`, `test/modules/mcq/author/coverage_screen_test.dart`

**Interfaces:**
- Produces: in the question editor, under Reference, a line showing `placePath` of the current reference, or
  "Can't read this reference" (amber, with an icon); an **How to find it** `AreaBox` with fields: Key words
  (comma-separated), Why here, Not here (place id), Why not, Index word. Empty fields save as no `find`.
  Coverage screen: per chapter, "n of m with How to find it".

- [ ] **Step 1: Write failing tests**: `'editing key words saves a find note'`; `'clearing every field removes the note'`;
  `'shows where the reference sits'`; `'warns when the reference cannot be placed'`; coverage `'counts find notes by chapter'`.
- [ ] **Step 2: Run** — FAIL. **Step 3: Implement.** **Step 4: Run** plus `test/modules/mcq/author/author_colours_test.dart` — PASS.
- [ ] **Step 5: Commit** `feat: write How to find it in the Author area`

### Task 16: Author area — book outline, guide, and checking index words

**Files:**
- Create: `lib/modules/mcq/author/book_settings.dart`
- Modify: `lib/modules/mcq/author/bank_settings_screen.dart`, `lib/modules/mcq/author/bank_editor.dart`
  (`saveBook(String folder, List<BookEntry>)`, `saveGuide(String folder, List<GuideRule>)`)
- Create: `packages/reference_books/lib/src/find_check.dart`, `packages/reference_books/bin/find_check.dart`
- Modify: `packages/reference_books/tool/README.md`, `AGENTS.md`
- Test: `test/modules/mcq/author/book_settings_test.dart`, `packages/reference_books/test/find_check_test.dart`

**Interfaces:**
- Produces:
  - **Book outline** editor: rows of id, title and "Confused with" (comma-separated ids), indented by level;
    add, remove, reorder; validation issues shown inline. **Guide** editor: title, text, places per rule.
  - `List<FindProblem> checkIndexWords(Map<String, Set<String>> index, Iterable<Question> questions)` —
    `index` maps an index entry (lower-cased) to the regulation numbers it lists; a problem when a question's
    `find.index` isn't an entry, or none of its numbers is `samePlace` as the question's place.
  - `dart run reference_books:find_check <bank folder>` reads the index pages from
    `reference-materials/BS 7671.checked/` (from the page whose first heading is `INDEX` to the end) and prints
    one line per problem: question id and the reason, never book text.
  - `AGENTS.md`: a line under Tags for `find`, `book`, `guide` and `order: exam`; the new command in Commands.

- [ ] **Step 1: Write failing tests**: editor `'adding a confusion saves it to bank.yaml'`, `'an unknown id is shown as a problem'`,
  `'guide rules save and reload'`; `find_check_test.dart` with made-up index text:
  `'an index word that leads to the place passes'`, `'an index word that is not in the index is a problem'`,
  `'an index word that leads elsewhere is a problem'`.
- [ ] **Step 2: Run** `flutter test test/modules/mcq/author/book_settings_test.dart` and
  `cd packages/reference_books; dart test test/find_check_test.dart` — FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** both, then the full suites: `flutter test`, `cd packages/bank_format; dart test`,
  `cd packages/reference_books; dart test`, and `flutter analyze` — all PASS, no analyser issues.
- [ ] **Step 5: Commit** `feat: edit the book outline and guide, and check index words`

---

## After the code (not part of this plan)

Drafting content for the 2382 bank, in batches like the question drafts and marked `claude-draft`: the `book`
outline with overlaps (the first list is in the spec), the `guide` rules, then `find` notes for Parts 4 and 5,
each batch run through the validator, `copy_check` and `find_check`. It goes on the banks drafts branch, and to
banks `main` only after an app that reads these fields is released.
