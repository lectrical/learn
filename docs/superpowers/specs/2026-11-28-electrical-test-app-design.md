> **Superseded** by `docs/superpowers/specs/2026-11-29-lectrical-learn-design.md` and `docs/superpowers/plans/2026-11-29-lectrical-learn-v1.md`. Kept for history only.

# Electrical Test Study App — Design

Date: 2026-11-28
Status: Draft for approval

## Intent

A personal study app for UK electrical qualifications: the wiring regulations (BS 7671), inspection and testing, and the other courses the owner is studying. The owner writes their own multiple-choice questions, organises them by topic, and tests themselves. The scores show which topics need more work.

The owner builds the app on a Windows PC, but uses it mostly on an Android phone, often away from a desk (in the van, on site), so it must work fully offline.

There is one user: the owner. They are both the person writing the questions and the person taking the tests.

## Goals

1. **Manage questions inside the app.** Add, edit, delete and search multiple-choice questions, and organise them into categories.
2. **Mock tests.** Quick practice sessions drawn from chosen categories.
3. **Full tests.** Saved exam-style papers with a fixed make-up, a time limit and a pass mark.
4. **Scores and progress.** Every attempt is recorded. The app shows results per test and accuracy per category over time, and lets the owner review wrong answers.
5. **Backup.** Export everything to a single file, and import it back on the same or another device.
6. **Runs on Android (main use) and Windows (testing during development)** from one codebase.

## Non-goals (for now)

- User accounts, logins or more than one user.
- Cloud sync between devices. This may come later; see "Built ready for sync" below.
- iOS, a web version or publishing on the Play Store. The app is installed on the owner's phone directly, as a debug build or a sideloaded APK.
- Written or long-answer questions. Multiple choice only.

## Anti-goals (a failure even if it technically works)

- Needing signal or internet to study or to add questions.
- Losing questions or score history: after an app update, a database change or a lost phone if a backup exists.
- Adding a question being so slow or fiddly on the phone that the owner gives up writing them.

## Constraints

- **Framework:** Flutter (Dart). One codebase for Android and Windows.
- **Database:** SQLite through the **Drift** package. Drift works on Android and Windows, unlike sqflite, and handles schema migrations.
- **Development machine:** Windows 11 PC. Git and Visual Studio 2022 are installed. Flutter, VS Code and Android Studio still need installing.
- **Builder:** a solo developer who is learning as they go. Prefer plain, well-known packages and a simple structure over clever architecture.

## Approaches considered

| Approach | Trade-off |
|---|---|
| **1. Database on the phone (SQLite), file export and import between devices — chosen** | Offline, free, simplest to build. Devices don't share data automatically. |
| 2. Database on the phone that syncs to an online one (e.g. Supabase) | Write questions at the PC, study on the phone, with automatic backup. Needs an online account; sync is the hardest part to get right, so roughly double the work. |
| 3. Online database only | Every device always sees the same data, but it doesn't work without signal, which breaks studying on site. |

**Chosen: approach 1.** It gives a working app soonest and fits mostly-offline phone use. The database is set up so approach 2 can be added later without starting over.

### Built ready for sync

These cost little now and make adding sync later straightforward:
- Every row uses a **UUID** as its ID, not an auto-increment integer.
- Every row has **`createdAt`** and **`updatedAt`** timestamps.
- Deletes are **soft deletes**: a `deletedAt` timestamp is set, and normal queries ignore those rows.

## What the owner decided

- Android app first, also runs on Windows.
- The app holds multiple-choice questions, categories, scores, mock tests and full tests.
- Questions are managed inside the app, not in a spreadsheet.
- The data is backed by a database.
- Development happens on the PC; the app is used mostly on the phone.
- Approach 1 and the toolset above.

## Design (claude's calls unless stated above, open to correction)

### Data

**Category**
- `id`, `name`, optional `parentId`, `sortOrder`, plus the timestamps.
- Categories can be nested, e.g. *BS 7671 → Part 4 Protection for safety*, or *Inspection & Testing → Earth fault loop impedance*. This lets one course be split into topics.
- Deleting a category that still holds questions is blocked. The owner must move or delete those questions first.

**Question**
- `id`, `categoryId`, `text`, optional `imagePath` (a circuit diagram, table or photo), optional `explanation` (why the answer is right), optional `reference` (e.g. "Reg 411.3.2", "Table 41.3"), plus the timestamps.
- Each question belongs to exactly one category.

**Answer option** (its own table)
- `id`, `questionId`, `text`, `isCorrect`, `sortOrder`.
- Each question has 2 to 6 options, 4 by default, with **exactly one correct answer**. That matches the City & Guilds style of exam.
- The option order is shuffled when a test is taken, unless the question is flagged `keepOptionOrder` (for options like "all of the above").

**Test template** (a full test)
- `id`, `name` (e.g. "2391-52 practice paper"), `timeLimitMinutes`, `passMarkPercent`, plus sections.
- **Section:** `categoryId` (including its subcategories) and `questionCount`. For example: 10 from *Part 4*, 5 from *Part 6*.
- Each time the test is started, questions are drawn at random from those categories.

**Attempt** (one sitting of a mock test or a full test)
- `id`, `type` (mock or full), optional `templateId`, `startedAt`, `finishedAt`, `timeLimitMinutes`, `scorePercent`, `passed`.
- **Attempt answer:** `attemptId`, `questionId`, the option chosen (or none if unanswered), `isCorrect`, `timeTakenSeconds`, and a **snapshot** of the question text, the options, the correct answer and the `categoryId` at the time of the attempt. Editing or deleting a question later doesn't change past results. Unanswered questions count as wrong.
- *Claude's call:* the per-category stats (accuracy, weakest categories) use a question's **current** category, so moving questions while reorganising carries their history with them. A per-section breakdown on a past full test's results uses the snapshot, so a finished paper always reads the same way it did when it was taken.

**Images** are copied into the app's own storage folder. The database stores only the file name.

### Mock test vs full test

| | Mock test | Full test |
|---|---|---|
| Set up | Pick categories and a number of questions each time (e.g. 20). Optional: "only questions I've got wrong before" | Pick a saved test template |
| Timer | Off by default, can be turned on | Always on. The test ends when time runs out |
| Feedback | Right or wrong straight after each answer, with the explanation | None until the end |
| Moving around | One question after another | Can skip, flag questions and go back before submitting |
| End | Score and a list of wrong answers | Score, pass or fail against the pass mark, a breakdown per section, and a review of every question |

If the app is closed in the middle of a test, the attempt is saved and can be resumed. A full test's timer keeps counting real time while the app is closed.

### Screens

1. **Home:** start a mock test, list of full tests, recent scores, the 3 weakest categories.
2. **Question bank:** a category tree with a count of questions in each. Tap a category to see its questions, with search across all question text. Add, edit, move and delete questions and categories.
3. **Question editor:** question text, an optional image (camera or gallery), the options with a "correct" toggle, the explanation, the reference, and the category. A "Save and add another" button keeps the same category, so writing many questions is quick.
4. **Mock test setup:** choose categories, the number of questions, whether the timer is on, and whether to use wrong answers only.
5. **Full tests:** a list of templates, plus an editor for the name, time limit, pass mark and sections.
6. **Test runner:** shows one question at a time with a progress bar and the timer. For full tests it also has a flag button and a question overview.
7. **Results and review:** the score, pass or fail, a per-section breakdown, and the questions one by one with your answer, the correct answer and the explanation.
8. **Progress:** a history of attempts and accuracy per category, with a chart of scores over time.
9. **Settings:** export a backup, import a backup, a default timer setting and the theme (light or dark).

### Backup format

- Export makes one `.zip` file holding a `data.json` (every table, including soft-deleted rows) and an `images/` folder.
- The phone's share sheet sends it to Drive, email or the PC.
- **Import replaces everything** on the device, after a warning and confirmation. Merging two sets of data is left to the future sync work.
- The JSON includes a `schemaVersion` so older backups can still be imported after the database changes.

### Packages (the builder may swap like for like)

drift and drift_flutter (database), flutter_riverpod (state), go_router (navigation), image_picker (images), file_picker and share_plus (backup), archive (zip), fl_chart (charts), uuid.

### Testing

- Unit tests cover: drawing questions for a test (counts, subcategories, not enough questions), scoring and pass or fail, the timer running out, and a backup round trip (export, then import, gives the same data).
- Database migration tests are added from the second version of the schema onwards.
- Manual checks happen on the owner's Android phone over USB, and on Windows.
- *Claude's call:* sign every Android build with the same key, so installing an update keeps the phone's data instead of forcing an uninstall that wipes it.

## Left to the builder

- The exact folder structure, widget breakdown and Riverpod patterns.
- Visual styling, beyond being clear and readable on a phone in daylight.
- Package versions.
- How to show "not enough questions in this category for the test" (warn and use what there is, or block the test).
- Whether to include a few sample questions on first launch so the app isn't empty.
