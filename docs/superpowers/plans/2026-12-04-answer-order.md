# Answer order Implementation Plan

**Goal:** answers in bank order by default, shuffled when the learner chooses, one saved setting.
**Spec:** `docs/superpowers/specs/2026-12-04-answer-order-design.md`

## Global Constraints

- UK English; forui widgets (`ChoicePill`, `SectionHeading`); write the failing test first.

### Task 1: Snapshot and sessions

- `snapshotOf(String bankId, Question q, Random random, {bool shuffle = false})` in `engine/snapshot.dart`:
  shuffles only when `shuffle && !q.keepOrder`.
- `SessionRepository.start(..., bool shuffleAnswers = false)` passes it on.
- Tests (`snapshot_test.dart`, `session_repository_test.dart`): bank order by default; shuffles
  with `shuffle: true`; `keep_order` never shuffled; `start` with and without `shuffleAnswers`.

### Task 2: Setting

- `SettingsRepository.shuffleAnswers` (default false) and `setShuffleAnswers(bool)`; test in `settings_test.dart`.

### Task 3: Screens

- `startSession` reads `ref.read(settingsProvider).shuffleAnswers` and passes it to `repo.start`.
- Practise options: heading "Question order"; new "Answer order" row, pills **Fixed** (`FLucideIcons.lock`)
  and **Shuffled** (`FLucideIcons.shuffle`); summary adds "Answers fixed" / "Answers shuffled" after the question order.
- Mock setup: "Answer order" heading (first) and the same pills above Papers.
- Tests: practise summary and popup choice saved; mock pills saved; a started session follows the setting.
  Update the `'Up to 20 · Random · No timer'` strings in tests.

## Review Focus

- Changing the setting while a session is open doesn't reorder its answers.
- A `keep_order` question with Shuffled on stays in order.
- Results' "practise my mistakes" follows the setting.
