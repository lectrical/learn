# Question Writing Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Prepare everything for Claude to draft a weighted question for every BS 7671 regulation, definition and appendix table, and give the Author area the tools to check drafts and write questions by hand. Nothing is generated.

**Architecture:** `bank_format` gains a topic `weight` and a section `share`. The engine's picker draws topics by weight within a section, and sections by share in practice. `reference_books` gains a reference parser and three commands: `question_targets`, `coverage` and `copy_check`. The Author area gains topic weights, shares, a regulation panel and a coverage screen. A helper brief and the banks repo's notes make the run ready to start.

**Tech Stack:** Dart 3.14, Flutter 3.50.1 with forui, `package:test` and `flutter_test`, Riverpod as the app already uses it.

**Spec:** `docs/superpowers/specs/2026-12-07-question-writing-design.md`

## Global Constraints

- **Language and code style:**
  - UK English in names we choose, comments, test names, docs and screens.
  - Plain readable code, lines up to 120 columns.
  - Write a failing test first, then the code.
- **Copyright:**
  - Nothing from `reference-materials/` is ever committed.
  - Tests use made-up regulations and text only.
  - The learner app never reads `.regs`.
- **Values from the spec:**
  - `weight` is a whole number 1–5 on a topic (not a skill, not a question). Absent means 3, or the parent topic's weight
    for a smaller topic; the writer leaves out a 3.
  - The topics, their weights and what they cover are the table in the spec's "Topics and their weights".
  - `share` is a whole-number percentage, 1–100, on top-level sections only. When any top-level section has one, they must add up to 100.
  - `copy_check` fails a run of 8 or more words shared with the checked text. Words are compared in lower case with punctuation removed.
  - Targets come in batches of about 25. A batch never spans a chapter, or a section in Part 7.
  - The labels are `claude-draft` and `source: A2:2022+A3:2024`.
  - Learning-outcome section ids:
    - Part 1 → `lo1-scope-principles`
    - Part 2 → `lo2-definitions`
    - Part 3 → `lo3-general-characteristics`
    - Part 4 → `lo4-protection-for-safety`
    - Part 5 → `lo5-selection-erection`
    - Part 6 → `lo6-inspection-testing`
    - Part 7 → `lo7-special-locations`
    - Part 8 and the appendices → `lo8-part-8-appendices`
- **Screens:**
  - Build them with forui and the shared widgets in `lib/core/widgets/`, with corners from `app_theme.dart`.
  - No Material widgets.
- **Commits:**
  - Commit as lectrical with the anonymous address; the pre-push hook enforces it.
  - End every commit message with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
  - No pushes unless the owner says.
- **The banks repo** (`Documents/Lectrical/question-banks`) is a separate git repo: commit there in its own steps.

## Review Focus

1. **A top-level section with a share but no candidate questions** (filtered out by tags). Practice must still fill its count from the other sections, never stall or divide by zero. Tested in Task 2.
2. **Picking in bank order** (`random: false`) must ignore weights completely. Tested in Task 2.
3. **A reference naming a regulation that doesn't exist** (a typo) covers nothing. `coverage` must not crash and must still list the real regulation as missing. Tested in Task 5.
4. **A target whose text is shorter than 8 words** (a short definition) can never fail `copy_check`. Tested in Task 6.
5. **Labels with colons and plus signs** (`source: A2:2022+A3:2024`) must survive write and read unchanged. Tested in Task 1.

---

### Task 1: Topic `weight` and section `share` in the bank format

**Files:**
- Modify:
  - `packages/bank_format/lib/src/models.dart`: `TagDef`, `SectionDef`, and both `copyWith`s.
  - `packages/bank_format/lib/src/parser.dart` (`_tags`, around line 180)
  - `packages/bank_format/lib/src/parser.dart`
  - `packages/bank_format/lib/src/validator.dart`
  - `packages/bank_format/lib/src/writer.dart`
- Test:
  - `packages/bank_format/test/parser_test.dart`
  - `packages/bank_format/test/validator_test.dart`
  - `packages/bank_format/test/writer_test.dart`

**Interfaces:**
- **Produces:**
  - `TagDef.weight`, an `int?` (null means not given), also in `copyWith` as `int? Function()?`.
  - `SectionDef.share`, an `int?`, also in `copyWith` as `int? Function()?`.
  - `Bank.topicWeightOf(Question q)`: the highest weight among the question's topic tags (a smaller topic without a
    weight takes its parent's; a topic without one counts 3), or 3 when it has no topic tag.
  - `bool get Bank.hasTopicWeights`: true when any topic has a weight.
  - Loading a bank reports a weight outside 1–5, a weight on a skill, top-level shares that don't add up to 100, and a
    share on a child section.
  - The writer writes a topic's `weight:` only when it is set and isn't 3, and `share:` when it is set.

- [ ] **Step 1: Failing tests**
  - Parser:
    - `'reads a topic weight'`
    - `'reads a section share'`
  - Models:
    - `'a question takes the highest weight of its topics, and 3 with none'`
    - `'a smaller topic without a weight takes its parent's'`
  - Validator:
    - `'a topic weight must be 1 to 5'`
    - `'skills have no weight'`
    - `'top-level shares must add up to 100'`
    - `'only top-level sections may have a share'`
  - Writer:
    - `'writes a topic weight only when it is not 3'`
    - `'writes a section share'`
    - `'labels with colons survive a round trip'`: labels `['claude-draft', 'source: A2:2022+A3:2024']` come back
      unchanged. This may already pass; it pins the behaviour.
- [ ] **Step 2: Run** `cd packages/bank_format; dart test`. Expected: the new tests fail, and the existing ones pass.
- [ ] **Step 3: Implement.** Read and write `weight` beside a topic's `title`; put the checks where the loader reports
  other bank-level issues.
- [ ] **Step 4: Run** `dart test; dart analyze`. Expected: PASS, no issues.
- [ ] **Step 5: Commit** `feat: topic weight and section share in the bank format`.

### Task 2: Picking by topic weight, with shares in practice

**Files:**
- Modify:
  - `lib/modules/mcq/engine/selection.dart`
  - `packages/bank_format/lib/src/models.dart`: `Bank.topSectionOf`, if the bank has no such helper.
- Test: `test/modules/mcq/engine/selection_test.dart`

**Interfaces:**
- **Consumes:** `Bank.topicWeightOf`, `Bank.hasTopicWeights` and `SectionDef.share` from Task 1.
- **Produces:** `pickQuestions` keeps its signature. With `random: true` it orders each request's candidates by the key
  `pow(u, 1 / chance)`, highest first, where `u` comes from `rng.nextDouble()`.
  - **Pool:** with shares in use (every top-level section among the candidates has one), each top-level section's
    candidates are a pool; otherwise all the request's candidates are one pool.
  - **Groups:** when `bank.hasTopicWeights`, a pool's candidates are grouped by their highest-weighted topic tag (the
    first on a tie; untagged ones form one group). Otherwise the pool is one group of weight 1.
  - `chance = poolFactor × groupWeight / (sum of group weights in the pool) / (candidates in the group)`, where
    `poolFactor` is the pool's share, or 1 with one pool.
  - `String topSectionOf(String sectionId)` on `Bank` returns the top-level section id above a section.

- [ ] **Step 1: Failing tests** (a made-up bank, `Random(1)`, many runs counted):
  - `'with no topic weights or shares, picking is an ordinary shuffle'`: same order as before for the same seed. If the
    old shuffle can't be matched exactly, test instead that every question is about equally likely first, and record a
    ruling.
  - `'a weight-5 topic comes up about five times as often as a weight-1 topic'`: picking one question 10,000 times, the
    ratio is between 4 and 6.
  - `'a topic with few questions still comes up by its weight'`: topic A (weight 5) holds 1 question, topic B (weight 5)
    holds 20; over 10,000 single picks A is 45–55%.
  - `'a bank whose topics have no weights picks every question equally'`: topics of 1 and 20 questions, no weights; A is
    under 10%.
  - `'practice follows section shares, however many questions each section has'`: section A has a 75 share and 1 question, B has a 25 share and 30 questions. Over 10,000 single picks, A's share is 70–80%.
  - `'a section with a share but no candidates leaves the count to the others'` (Review Focus 1)
  - `'bank order ignores weights'` (Review Focus 2)
  - `'a mock template section draws by topic weight within it'`
- [ ] **Step 2: Run** `flutter test test/modules/mcq/engine/selection_test.dart`. Expected: the new tests fail.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `flutter test test/modules/mcq/engine; flutter analyze`. Expected: PASS.
- [ ] **Step 5: Commit** `feat: pick questions by topic weight, and by section share in practice`.

### Task 3: Reading what a reference covers

**Files:**
- Create: `packages/reference_books/lib/src/references.dart`, exported from `lib/reference_books.dart`
- Test: `packages/reference_books/test/references_test.dart`

**Interfaces:**
- **Produces:**
  - `class Covered { final Set<String> regs; final Set<String> tables; final Set<String> definitions; }`
  - `Covered readReference(String reference)`:
    - It reads regulation numbers (`411.3.2.2`, from `Reg`/`Regs` lists joined by `,`, `and` or `&`).
    - It reads table ids, normalised as `Table 41.1`.
    - It reads definition terms after `Part 2 (Definitions):`, with case kept.

- [ ] **Step 1: Failing tests**, using reference shapes from the real bank:
  - `'reads one regulation'`: `BS 7671 Reg 643.3.2`
  - `'reads a list of regulations'`: `BS 7671 Regs 110.1 and 110.2`, and `Regs 411.3.2, 411.3.3 & 411.4.1`
  - `'reads a table'`: `BS 7671 Table 41.1`, and `TABLE 4D1A` normalised
  - `'reads a definition term'`: `BS 7671 Part 2 (Definitions): Earthing`
  - `'a bare chapter, part or appendix covers nothing'`: `BS 7671 Chapter 33`, `Part 8`, `Appendix 5`
  - `'a number in words, like system figures, is not read as a regulation'`: `Reg 312.2 (system figures)` gives only `312.2`
- [ ] **Step 2: Run** `cd packages/reference_books; dart test test/references_test.dart`. Expected: FAIL to compile.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `dart test; dart analyze`. Expected: PASS.
- [ ] **Step 5: Commit** `feat: read what a question reference covers`.

### Task 4: Targets and the `question_targets` command

**Files:**
- Create:
  - `packages/reference_books/lib/src/targets.dart`
  - `packages/reference_books/lib/src/topics.dart`
  - `packages/reference_books/bin/question_targets.dart`
  - `packages/reference_books/tool/topics.yaml`: the spec's topic table as `topic-id: [keys]`, numbers only, with a
    comment saying the weights live in the bank.
- Test:
  - `packages/reference_books/test/targets_test.dart`
  - `packages/reference_books/test/question_targets_cli_test.dart`

**Interfaces:**
- **Consumes:** the `.regs` output of `index_book`:
  - Chapter files with `## <number> <title>  (page N)` blocks.
  - `part-2-definitions.md`.
  - `index.json` with `regs`, `tables` and `appendices`.
- **Produces:**
  - `enum TargetKind { regulation, definition, table }`
  - `class Target { final TargetKind kind; final String id; final String title; final String section; final String topic;
    final String group; final List<String> text; }`
  - `Map<String, List<String>> readTopicKeys(String yaml)` and `String? topicFor(Target t, Map<String, List<String>> keys,
    {String? appendix})`, following the spec's matching rules: one or two digits is a part or chapter, three or more a
    regulation and everything under it, `Appendix N`, `Appendix`, `Part 2`; the longest key wins.
  - `bool covers(Covered c, Target t)` (with `Covered` from Task 3): a regulation is covered by its own number or by a
    parent number (`411.3` covers `411.3.1`). A table and a definition are covered when named. A bare chapter, part or
    appendix covers nothing.
    - `id` is like `411.3.2.2`, `Table 4D1A` or `Earthing`.
    - `group` is the chapter file, `definitions`, or the appendix name.
  - `List<Target> findTargets(Map<String, String> files)`, where `files` maps a file name in `.regs` to its content. It follows the rules in the spec's calls 1 and 8:
    - A regulation is skipped when its title and text are empty, `Not used` or `Deleted…`.
    - A definition is a line `Term. …`.
    - A table is one whose first page is in an appendix's pages. Its `text` is left empty, because the command fills it from the checked pages.
  - `String sectionFor(String regNumber)`: the Part-to-section mapping from Global Constraints.
  - `List<List<Target>> batchTargets(List<Target> targets, {int size = 25})`: in order, never across a `group`.
  - Command `question_targets <folder> "<name>"`:
    - It reads `<name>.regs/`, `<name>.checked/` (for table pages) and `tool/topics.yaml`.
    - A target no key matches stops the command with exit 1, naming the target, so no target goes without a topic.
    - It writes `<name>.targets.json` (a list of targets with text) and `<name>.batches.txt` (one batch per line, target ids separated by ` | `).
    - It prints the counts by kind and section.
    - Exits 64 on wrong usage, 1 when `.regs` is missing.

- [ ] **Step 1: Failing tests** (made-up `.regs` files):
  - `'a regulation with text is a target; Not used, Deleted and empty ones are not'`
  - `'a parent regulation with its own text is a target'`
  - `'each Part 2 definition line is a target named by its term'`
  - `'only tables in the appendices are targets'`
  - `'each target goes to its learning-outcome section'`
  - `'the longest topic key wins'`: with `rcd: [411.3.3]`, `ads: [411]`, `shock: [41]`, 411.3.3.1 is rcd, 411.4 is ads,
    412.1 is shock
  - `'a part key covers its regulations but not another part's'`: `7` matches 701.1 and not 71 or 17.1
  - `'appendix tables and definitions get their topics'`
  - `'a reference covers its regulation and the ones under it, and nothing else'`
  - CLI: `'stops and names a target with no topic'`
  - `'batches hold about 25 and never cross a chapter'`
  - CLI: `'writes targets and batches for a made-up book'`, `'says how to use it'`
- [ ] **Step 2: Run.** Expected: FAIL to compile.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `dart test; dart analyze`. Expected: PASS.
- [ ] **Step 5: Commit** `feat: question targets and batches from the checked regulations`.

### Task 5: The `coverage` command

**Files:**
- Modify: `packages/reference_books/pubspec.yaml`, to add the path dependency `bank_format: {path: ../bank_format}`.
- Create:
  - `packages/reference_books/lib/src/coverage.dart`
  - `packages/reference_books/bin/coverage.dart`
- Test:
  - `packages/reference_books/test/coverage_test.dart`
  - `packages/reference_books/test/coverage_cli_test.dart`

**Interfaces:**
- **Consumes:** `readReference` (Task 3), `Target`, `covers` and `batchTargets` (Task 4), and `loadBank` from `bank_format`.
- **Produces:**
  - `class Coverage { final Map<Target, List<String>> covered; final List<Target> missing; final Map<Target, String> skipped; }`
    - `covered` maps a target to its question ids.
    - `skipped` maps a target to its reason.
  - `Coverage coverageOf(List<Target> targets, Iterable<Question> questions, Map<String, String> skipped)`
  - Command `coverage <folder> "<name>" <bank folder>`:
    - It reads `<name>.targets.json` and `<name>.skipped.json`, which is optional and maps a target id to a reason.
    - It prints covered, missing and skipped counts by section and group, then lists the skips.
    - It writes the missing targets as `<name>.batches.txt`.

- [ ] **Step 1: Failing tests:**
  - `'a question covers the targets its reference names'`
  - `'a skipped target counts as done and is listed with its reason'`
  - `'a reference to a regulation that does not exist covers nothing'` (Review Focus 3)
  - CLI: `'writes the missing targets as batches'`
- [ ] **Step 2: Run.** Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `dart pub get; dart test; dart analyze`. Expected: PASS.
- [ ] **Step 5: Commit** `feat: coverage of the question targets by a bank`.

### Task 6: The `copy_check` command

**Files:**
- Create:
  - `packages/reference_books/lib/src/copy_check.dart`
  - `packages/reference_books/bin/copy_check.dart`
- Test:
  - `packages/reference_books/test/copy_check_test.dart`
  - `packages/reference_books/test/copy_check_cli_test.dart`

**Interfaces:**
- **Produces:**
  - `List<String> sharedRuns(String ours, List<String> theirs, {int words = 8})`: each run of `words` or more words, compared in lower case with punctuation removed, that appears in both.
  - Command `copy_check <folder> "<name>" <bank folder>`:
    - For each question, it checks the question, answers, hint and explanation against the `text` of every target its reference covers.
    - It prints `q-xxxxxxxx: "<run>"` for each hit.
    - Exits 1 when there are any hits, 0 when there are none.

- [ ] **Step 1: Failing tests:**
  - `'finds a run of eight words, ignoring case and punctuation'`
  - `'seven shared words are fine'`
  - `'a target shorter than eight words never fails'` (Review Focus 4)
  - CLI: `'exits 1 and names the question when a run is copied'`
- [ ] **Step 2: Run.** Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `dart test; dart analyze`. Expected: PASS.
- [ ] **Step 5: Commit** `feat: copy check of questions against the checked text`.

### Task 7: Topic weights, shares and checking drafts in the Author area

**Files:**
- Modify:
  - `lib/modules/mcq/author/tags_settings.dart`: a weight picker 1–5 on each topic (not on skills).
  - `lib/modules/mcq/author/question_editor.dart`: a "Mark checked" button, shown while the labels include
    `claude-draft`, that removes it.
  - `lib/modules/mcq/author/question_list.dart`: a filter for unchecked drafts.
  - `lib/modules/mcq/author/bank_settings_screen.dart`: a share field on top-level sections, with the total shown.
- Test: `test/modules/mcq/author/bank_editor_test.dart`, or a new `question_editor_test.dart` if that reads better.

**Interfaces:**
- **Consumes:** `TagDef.weight` and `SectionDef.share` (Task 1).

- [ ] **Step 1: Failing widget tests:**
  - `'a topic's weight is set and saved'`
  - `'Mark checked removes claude-draft and keeps other labels'`
  - `'the list can show only unchecked drafts'`
  - `'section shares are edited and their total shown'`
- [ ] **Step 2: Run** `flutter test test/modules/mcq/author`. Expected: FAIL.
- [ ] **Step 3: Implement** with forui, following the existing difficulty field and the list's other filters.
- [ ] **Step 4: Run** `flutter test; flutter analyze`. Expected: PASS, and `no_material_test` and `corners_test` stay green.
- [ ] **Step 5: Commit** `feat: topic weights, shares and checking drafts in the Author area`.

### Task 8: The regulation panel

**Files:**
- Modify:
  - `pubspec.yaml`: path dependency on `packages/reference_books`.
  - `lib/core/settings.dart`: `regsPath` and `setRegsPath`, empty by default.
  - The Settings screen's Author part: a folder field for "Checked regulations (.regs folder)".
  - `lib/modules/mcq/author/question_editor.dart`
- Create:
  - `lib/modules/mcq/author/regulation_panel.dart`
  - `lib/modules/mcq/author/regs_source.dart`, which reads a `.regs` folder into targets with `findTargets` and caches them.
- Test: `test/modules/mcq/author/regulation_panel_test.dart`

**Interfaces:**
- **Consumes:** `readReference` (Task 3), and `findTargets`, `covers` and `Target` (Task 4).
- **Produces:** `RegulationPanel(reference: String)`.
  - It shows the title and text of every target the reference covers.
  - It says "Choose the checked regulations folder in Settings" when `regsPath` is empty or missing.
  - It reads nothing over the network and writes nothing.

- [ ] **Step 1: Failing widget tests** (a made-up `.regs` folder in a temp directory):
  - `'shows the text of the regulation the reference names'`
  - `'shows each regulation of a list'`
  - `'asks for the folder when none is set'`
- [ ] **Step 2: Run.** Expected: FAIL.
- [ ] **Step 3: Implement.** The panel goes beside the editor on wide windows and under it on narrow ones, following `lib/core/layout.dart`.
- [ ] **Step 4: Run** `flutter test; flutter analyze`. Expected: PASS.
- [ ] **Step 5: Commit** `feat: checked regulation text beside the question editor`.

### Task 9: The coverage screen

**Files:**
- Create: `lib/modules/mcq/author/coverage_screen.dart`
- Modify: `lib/modules/mcq/author/author_shell.dart` (or the bank editor's menu), so the screen opens from the bank.
- Test: `test/modules/mcq/author/coverage_screen_test.dart`

**Interfaces:**
- **Consumes:** `coverageOf` (Task 5) and `regs_source.dart` (Task 8).
- **Produces:** a screen listing sections, then groups, with covered and missing counts.
  - Opening a missing target starts a new question in its section, with `reference` set to `BS 7671 Reg <id>`, `BS 7671 <table id>` or `BS 7671 Part 2 (Definitions): <term>`.
  - Opening a covered target lists its questions.
  - It reads `<name>.skipped.json` beside the `.regs` folder when it is there.

- [ ] **Step 1: Failing widget tests:**
  - `'shows covered and missing counts by section'`
  - `'a missing target starts a question with its reference filled in'`
  - `'skipped targets are shown with their reason'`
- [ ] **Step 2: Run.** Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `flutter test; flutter analyze`. Expected: PASS.
- [ ] **Step 5: Commit** `feat: coverage screen in the Author area`.

### Task 10: The drafting brief, the banks repo notes, and a dry run

**Files:**
- Create: `packages/reference_books/tool/question-brief.md`
- Modify:
  - `packages/reference_books/tool/README.md`: a "Drafting questions" section.
  - `AGENTS.md`: the new commands and Author tools, in one or two lines each.
- **In the banks repo:**
  - `AGENTS.md`: topic `weight` and section `share`, and the two labels.
  - `schema/bank.schema.json`: `weight` on topics, `share` on sections.
  - `banks/bs7671-2382/bank.yaml`: the shares 7, 3, 10, 25, 23, 7, 12, 13, and the spec's 29 topics with their titles
    and weights.

**Interfaces:**
- **Consumes:** everything above.

- [ ] **Step 1: Write the brief.** It follows the spec's "The drafting brief":
  - What a helper reads: only its batch's targets, from `<name>.targets.json`.
  - What it writes: one question per target, appended to its section file without an `id`, or a skip with a reason in `<name>.skipped.json`.
  - `tags: [<the target's topic>]`, the two labels, and own words only.
  - The first batch also tags the existing 60 questions with topics.
  - Its reply: one line per target.
  - Copy the style rules from the banks repo's `AGENTS.md` by reference, not by repeating them.
- [ ] **Step 2: Write the README section.** The run, in order:
  1. `question_targets`
  2. `coverage`
  3. A trial batch on a branch of the banks repo, for the owner to check.
  4. Each later batch: the validator with the id fix, then `copy_check`, then `coverage`. One Sonnet helper at a time.
- [ ] **Step 3: Update the banks repo** files listed above, then run its validator (`dart run bank_format:validate <banks folder>` from `packages/bank_format`). Expected: no issues. Commit in the banks repo: `docs: topic weight and section share; topics and shares for the 2382 bank`.
- [ ] **Step 4: Dry run on the real book** from `packages/reference_books`:
  - `dart run reference_books:question_targets ../../reference-materials "BS 7671"`. Expected: about 1,693 regulations, about 270 definitions and 61 tables, and every
    target with a topic.
  - `dart run reference_books:coverage ../../reference-materials "BS 7671" "<banks folder>/banks/bs7671-2382"`. Expected: a few covered from the 60 existing questions; the rest missing, in batches.
  - `git status` shows nothing from `reference-materials`.
- [ ] **Step 5: Commit** `docs: drafting brief and how to run it`.

## How the run starts later (not part of this plan)

Ask a Sonnet session to follow `tool/README.md` "Drafting questions", starting with the trial batch.
