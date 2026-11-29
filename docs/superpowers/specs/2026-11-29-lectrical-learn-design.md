# Lectrical Learn — Design (v2)

Date: 2026-11-29
Status: Approved 2026-11-29. Plan: `docs/superpowers/plans/2026-11-29-lectrical-learn-v1.md`
Supersedes: `2026-11-28-electrical-test-app-design.md` and the plan `docs/superpowers/plans/2026-11-29-electrical-test-app.md`. Both are kept for history but are no longer followed.

## Intent

Lectrical Learn is a self-learning app whose core is an **exceptional interactive multiple-choice experience**. It should be easy enough for anyone to use, polished and visually clear. The first content is UK electrical: BS 7671, inspection and testing, and related courses.

**The first version is built around the owner's own needs.** The owner writes and manages the question banks on a **Windows PC** and studies mostly on an **Android phone**, using a sideloaded build. Publishing on the Play Store, supporting iOS, sharing banks with other people and taking contributions all come later. The design must not block any of them.

The app must be **easy to extend** with other learning tools without a big rewrite: calculators (e.g. Ohm's law), HSE documents (e.g. GS38), flashcards and other visual aids.

## Goals (v1)

1. **A great learner experience on the phone:** interactive multiple-choice questions with pictures, strong use of colour and clear separation, green for correct and red for wrong, and good explanations.
2. **Two study modes:**
   - **Practice:** instant feedback and **hints**.
   - **Mock test:** exam conditions, with a timer, **no hints** and results only at the end.

   Both modes have easy navigation, and **pausing to leave and come back**.
3. **A solid admin side on Windows:** creating and changing banks, sections, questions and tests is easy and intuitive, and validation stops broken content from being published.
4. **Question banks are stored as plain text files** (YAML), so they're easy to read, change, compare and host online.
5. **Publishing through a public GitHub repo.** The Windows app publishes with one button. The phone downloads updates with one button and works offline after that.
6. **Built-in support for Claude and Gemini.** Either assistant can read, write and check banks safely, using the same files and rules the app uses.
7. **A module structure.** Multiple-choice learning is the first module, and calculators, documents and flashcards can be added later as new modules.

## Non-goals (v1)

- Building an iOS app. The code must stay iOS-compatible: only plugins that support iOS, and no Android-only code paths outside a platform check.
- Publishing on the Play Store.
- Supporting other users: no accounts, sign-ups, other people's repos or a contribution workflow.
- Private banks repos. Settings allow an optional token, but v1 is tested against a public repo.
- Editing questions on the phone. The phone is for learners only.
- Syncing progress between devices. Each device keeps its own scores.
- The extension modules themselves (calculators, GS38, flashcards). v1 builds only the place where modules plug in.

## Anti-goals (a failure even if it works)

- The question format becomes so complex that editing a file by hand or with an AI is error-prone.
- A bad edit (a missing image, two correct answers, a duplicate ID) reaches the phone.
- Updating a bank wipes or scrambles the learner's progress.
- Adding the first extension module means changing core MCQ code beyond registering it.
- The learner screens are cluttered, or green and red are the only signal (colour-blind users need icons too).
- An access token is stored in plain text, written into a repo or shown in logs.

## Constraints

- **Flutter (Dart)**, one codebase. The Windows build includes the **Author** area. The Android build leaves it out. The platform is checked once, in the module registry.
- Development happens on a Windows 11 PC. Git and Visual Studio 2022 are installed. Flutter, Android Studio and VS Code still need installing.
- Claude writes the code, and the owner steers and tests. The code should be plain and readable, because the owner will maintain it.
- **App repo:** `github.com/lectrical/learn` (this repo). **Banks repo:** a separate public repo, default `github.com/lectrical/question-banks`, which can be changed in settings. *(Claude's call on the name.)*
- Every Android build, debug and release, is signed with the same upload key, so updates never force an uninstall.
- Content: the owner's own questions. They may cite BS 7671 regulation numbers but must not copy blocks of regulation text. HSE material such as GS38 can generally be reused with credit under the Open Government Licence.

## Approaches considered (getting banks from PC to phone)

| Approach | Trade-off |
|---|---|
| **A. Banks in a GitHub repo. The Windows app publishes with Git, and the phone downloads from GitHub — chosen** | One button on each side, free hosting, full history, and it suits sharing and contributions later. The phone needs a connection to update. |
| B. Banks built into the app | Fully offline, but every change, even a typo, means a rebuild and reinstall. |
| C. Export a file and copy it across by hand | No hosting, but it's manual every time and doesn't meet "easy to host online". |

The app also ships with a **starter copy** of the banks, so it works on first launch before any download.

**Starting content:** the owner is starting fresh, so there's nothing to migrate. The build creates the public banks repo `lectrical/question-banks`, but only once the owner says go at that step. It seeds the repo with one **sample bank** of about 15 questions written by Claude: a few each on BS 7671 Part 4 and on inspection and testing, with at least one image question and one question that has a hint. The sample shows how the format looks and gives the phone real content to test against. The owner checks it, then replaces or adds to it. The same sample bank is the starter copy built into the app.

## What the owner decided

- Develop on Windows, use mostly on Android, sideloaded. Support iOS and the Play Store later.
- The core is an exceptional, easy multiple-choice learning tool. Extensions come later without a big rewrite.
- Pictures, strong colour and separation, red for wrong and green for correct, and good explanations.
- Hints in practice mode only, never in mock tests. Easy navigation, timers, and pausing to leave.
- Banks, tests and categories are created and managed in the Windows app.
- Banks are in an easy-to-edit format that's easy to host online, and they live in GitHub repos.
- Publishing goes through GitHub, and the phone downloads from there.
- The app lets you configure the repo details and Git credentials.
- The banks repo is public to start.
- Built-in support for Claude and Gemini.
- For now the app is built for the owner's own needs, not for other users.

## Design (Claude's calls unless listed above; open to correction)

### 1. The question bank format (the heart of the system)

**Banks repo layout:**
```
question-banks/
  README.md
  AGENTS.md                  instructions for any AI assistant (Gemini CLI reads it)
  CLAUDE.md                  one line: "@AGENTS.md" so Claude Code reads the same file
  GEMINI.md                  one line pointing to AGENTS.md
  schema/bank.schema.json    JSON Schema for bank.yaml
  schema/section.schema.json JSON Schema for section files
  schema/tests.schema.json
  .github/workflows/validate.yml   runs the validator on every push and PR
  banks/
    bs7671/
      bank.yaml
      tests.yaml
      sections/
        part-4-protection.yaml
        part-6-inspection-testing.yaml
      images/
        table-41-1.png
```

**`bank.yaml`:**
```yaml
id: bs7671                 # stable, lowercase-kebab, never changes
title: BS 7671 Wiring Regulations
description: 18th Edition — questions by Part.
colour: "#F5A623"          # the bank's accent colour in the app
icon: menu_book            # a Material icon name
authors: [lectrical]
licence: CC-BY-4.0         # Claude's call; the owner can change it
sections:                  # the section tree; order here = display order
  - id: part-4
    title: Part 4 — Protection for safety
    file: sections/part-4-protection.yaml
    children:
      - id: part-4-ads
        title: Automatic disconnection
        file: sections/part-4-ads.yaml
  - id: part-6
    title: Part 6 — Inspection and testing
    file: sections/part-6-inspection-testing.yaml
```
- **Sections** are the "categories". They can nest to any depth, but the editor encourages no more than 3 levels. Each section has its own questions file, which keeps files small and makes changes easy to compare. A section with only children may leave out `file`.
- *Tags* (below) cut across sections, for topics like "earthing" that appear in several Parts.

**Section file** (e.g. `sections/part-4-ads.yaml`):
```yaml
section: part-4-ads
questions:
  - id: q-7f3a2c9e                  # stable; generated by the app or validator, never reused
    question: What is the maximum disconnection time for a 230 V final circuit not exceeding 32 A in a TN system?
    image: images/table-41-1.png    # optional, relative to the bank folder
    answers:
      - 0.2 s
      - text: 0.4 s
        correct: true
      - 1 s
      - 5 s
    keep_order: false               # optional; true for "all of the above" style
    hint: Look at Table 41.1.       # optional; practice mode only
    explanation: |                  # optional but encouraged; Markdown allowed
      Table 41.1 sets **0.4 s** for TN systems at 230 V on final circuits ≤ 32 A.
    reference: Reg 411.3.2.2, Table 41.1   # optional
    difficulty: 2                   # optional, 1 (easy) to 3 (hard)
    tags: [ads, earthing]           # optional
```
- An answer can be written as a plain string, or as `{text, correct}`. Writing it as a plain string means it is wrong. This keeps typing by hand light.
- **Rules:**
  - There are 2–6 answers, and exactly one is correct.
  - The question text and the answer texts aren't empty.
  - Every `id` is unique within the bank.
  - Every image path exists, is PNG, JPG or WebP, and is no bigger than 1 MB. The editor shrinks larger images when they're added.
  - Every section id in `bank.yaml` matches its file's `section:` value.
- The question `id` is the permanent key for a learner's progress. Editing a question's text keeps its ID, so its history is kept. Deleting a question and adding a new one gives a new ID.

**`tests.yaml`** (mock test templates for the bank):
```yaml
tests:
  - id: part-4-mock
    title: Part 4 mock paper
    time_limit_minutes: 45
    pass_mark_percent: 60
    sections:                 # questions drawn from each section and its children
      - section: part-4-ads
        count: 10
      - section: part-4
        count: 15
```

**Validator:** the parse and validate code is a pure Dart package (`packages/bank_format`). The app uses it, and so does a command-line tool:
```
dart run bank_format:validate <path-to-banks-repo>
```
- The tool reports `file:line — message` for each problem and exits with a non-zero code if it finds any.
- The GitHub Action and the AI assistants run the same command.
- `--fix-ids` adds IDs to questions that don't have one, which is handy when an AI writes new questions.

### 2. Claude and Gemini support

- **The banks repo's `AGENTS.md`** explains the format with examples and the rules, how to run the validator, and the writing guidelines: one correct answer, believable wrong answers, an explanation that teaches, and a hint that nudges without giving the answer away. It also covers the copyright rule (cite reg numbers, don't copy regulation text) and an important rule: never change or reuse an existing `id`. `CLAUDE.md` and `GEMINI.md` point to it, so both assistants follow the same instructions.
- **The app repo's `CLAUDE.md`, `GEMINI.md` and `AGENTS.md`** describe the architecture, how to add a module, and the commands for running, testing and building.
- **Live reload:** the Windows app watches the local banks folder. When Claude or Gemini (or VS Code) changes a file, the app reloads it and shows any validation errors. This means AI edits and app edits work together on the same files.
- No AI API is called from inside the app in v1. *(Claude's call: AI help happens in the files through the assistants. In-app generation can be added later as a module.)*

### 3. Publishing (Windows) and updating (phone)

**Windows, Settings → Publishing:**
- The repo URL, branch (default `main`), local folder (default `Documents\Lectrical\question-banks`), and the commit author's name and email.
- A GitHub fine-grained access token with "Contents: read and write" on the banks repo only. It's stored with `flutter_secure_storage` and **never** written to `.git/config`, the remote URL, logs or the repo. The app passes it to Git for one command at a time (for example through `GIT_ASKPASS`, or a one-off `-c http.extraHeader`).
- **Test connection** runs `git ls-remote`, then reports whether it can read, and whether a dry-run push succeeds.
- If the local folder is empty, **Clone**.

**The Publish panel on Windows:**
- It shows the changed files (from `git status`) grouped by bank, along with any validation errors. **Publish is disabled while any bank has errors.**
- Publishing:
  1. runs `git add -A`, then `git commit -m "<message>"` with the configured author;
  2. runs `git pull --rebase`, then `git push`.
- *Claude's call (from the builder check):* there is **no hand-bumped version number and no generated catalog file**. A push from anywhere (the Windows app, Claude or Gemini in VS Code, or the GitHub website) reaches the phone the same way, and there's nothing to conflict on.
- The commit message defaults to "Update <bank titles>" and can be changed.
- If the pull hits a conflict, the app stops and shows: "The online copy changed in a way that clashes with yours. Open the folder in VS Code to fix it." It never force-pushes.
- **Get latest** runs `git pull --rebase` on its own, for when the AI assistants have pushed changes from elsewhere.

**Phone, Settings → Question banks:**
- The repo (`owner/name`), the branch and an optional token.

**Updating banks on the phone:**
1. Call `GET https://api.github.com/repos/<owner>/<repo>/commits/<branch>` and compare the commit SHA with the one last installed. If it's the same, show "Up to date" and download nothing.
2. If it's different, download the repo zip for that commit (`https://codeload.github.com/<owner>/<repo>/zip/<sha>`), then validate every bank in it with `bank_format`.
3. Swap in only the banks that pass. A bank that fails keeps its old copy, and the phone shows "<bank> has errors in the online copy — kept your current version".
4. For each bank the phone stores a content hash, which `bank_format` computes from the bank's files. That lets it say which banks actually changed, for example "BS 7671 updated: 12 new questions".

The banks are stored as files in app storage. The update runs when **Update banks** is pressed, and once at launch if the last check was more than a day ago and there's a connection. Learners choose which downloaded banks show on their home screen.

### 4. App structure (for easy extension)

```
packages/bank_format/     pure Dart: models, YAML parse, validation, CLI (no Flutter)
lib/
  core/                   theme, router, settings, storage, platform checks
  modules/
    module.dart           abstract class LearningModule
    registry.dart         const modules = [McqModule(), /* later: CalculatorsModule(), DocumentsModule(), FlashcardsModule() */]
    mcq/                  the multiple-choice module: learner + author
      learn/              home, practice, mock tests, results, progress
      author/             Windows-only editors and publishing
      data/               bank repository, progress DB, sync
```
- **`LearningModule`** has: `id`, `title`, `icon`, `colour`, `List<RouteBase> routes`, `Widget homeTile(BuildContext)`, optional `Widget? settingsSection(BuildContext)`, and `bool get availableOnThisPlatform`.
- The home screen and router are built from the registry. **Adding a module means adding a folder plus one line in `registry.dart`.**
- Each module owns its own data. Modules may read the `bank_format` models; flashcards, for example, can reuse bank questions. Modules never import each other's internals.

### 5. The learner experience (phone, and Windows for testing)

**Look and feel:**
- Material 3, with light and dark themes. Each bank's `colour` tints its screens.
- Sections are shown as cards with clear spacing.
- Large tap targets: answer cards at least 56 px tall.
- **Correct** answers get a green card with a ✓ icon, and **wrong** answers a red card with a ✗ icon. Both always come with the icon and a label, so the meaning never relies on colour alone.
- A short colour fade and a light vibration when an answer is chosen. These can be turned off.
- Images can be tapped to view full screen, with pinch-to-zoom.
- Explanations are rendered as Markdown.

**Home:**
- A "continue" card for any paused session.
- The banks, each with a progress ring showing the share of its questions answered correctly at least once.
- Quick actions: Practice, Mock test, Review mistakes.
- The module tiles (only MCQ in v1).

**Practice mode:**
- **Choose:** a bank, sections (ticking a section includes its children), the number of questions (10/20/30/50/all), and an order (random or as written). There are also filters for *only unanswered*, *only wrong last time*, *only bookmarked*, *difficulty* and *tag*.
- **During a question:**
  - A **Hint** button, if the question has a hint. Using it is recorded.
  - After answering: an instant right or wrong, the correct answer highlighted, the explanation and the reference.
  - **Next** or **Previous**, or swipe.
  - A **bookmark** star, and **Report a problem**. *(Claude's call.)* This opens the phone's share sheet with a short note: the bank, the question ID, the question text and what you typed. You send it to yourself by email or a messaging app, and the Windows editor's search finds the question by its ID. The phone keeps a list of the reports it has sent. GitHub Issues can replace this later.
- **Timer:** optional and off by default. It counts up, or down if a limit is set.

**Mock test mode:**
- Start one from a bank's `tests.yaml` template, or a **Custom mock** (choose sections, count, time and pass mark).
- Timed, with no hints and no right or wrong until the end.
- A question grid shows each question as answered, unanswered or flagged, and you can jump to any of them.
- Flag, Previous and Next.
- Submit shows a confirmation that lists how many are unanswered and flagged.

**Pausing (both modes):**
- A **Pause** button stops the timer and shows a "Paused" screen, with **Resume** and **Leave and resume later**.
- If the app goes to the background or is closed, the session is **paused automatically**. *(Claude's call: the owner asked to pause in order to leave, so the timer never runs while paused or closed.)*
- Paused sessions appear on Home.
- Only one session can be active per mode. Starting a new one asks before discarding the paused one.

**Results:**
- The score as "x / n (p%)", and Pass or Fail for mock tests.
- A breakdown by section.
- Time taken, and the number of hints used in practice.
- Review all questions, or just the wrong ones. "Practise my mistakes" starts a new practice session from the questions you got wrong.

**Progress:**
- For each bank and section: accuracy, how many questions have been seen out of the total, and the weakest sections. A section only appears in the weakest list once you've answered at least 5 of its questions.
- A chart of mock test scores over time.
- History, where tapping an entry opens its results.

**Progress data:**
- Stored on the device in SQLite (Drift).
- Keyed by `bankId` + `questionId`.
- Each answer saves a snapshot of the question as it was shown (text, answers in the order they were displayed, the correct answer and the section), so past results don't change when a bank is updated.
- Questions removed in an update keep their history and are left out of the coverage stats.
- Progress can be exported and imported as a zip backup, since there's no cloud sync.

### 6. The admin experience (Windows Author area)

The Author area has a three-pane layout:
- **Left:** a tree of banks and sections. Drag to reorder or move. Right-click to add, rename or delete. A section can only be deleted once it's empty; otherwise the app offers to move its questions first.
- **Middle:** the questions in the selected section, with search across the bank by text, tag or ID. There are filters for: has errors, no explanation, no hint. Several questions can be selected to move, tag or delete.
- **Right:** the question editor:
  - fields for the question, the answers (with a radio button for the correct one, add and remove, and reorder), hint, explanation (with a Markdown preview), reference, difficulty, tags and image;
  - images can be dragged and dropped or pasted, and they're resized and copied into the bank's `images/` folder;
  - validation shows inline as you type;
  - a **phone preview** shows how the question looks in practice mode, with a correct/wrong toggle.

**Shortcuts:** Ctrl+N adds a new question in the current section. Ctrl+S saves (the app also autosaves to the files). Ctrl+Enter saves and adds another. Ctrl+F searches.

**Other screens:**
- **Tests editor:** edits `tests.yaml` for each bank. It shows the number of questions available in each section and warns when a section has fewer than asked for.
- **Bank settings:** title, description, colour, icon and licence.
- **Import:** a CSV for adding many questions at once, with the columns `section, question, a, b, c, d, e, f, correct, hint, explanation, reference, tags, image`.
  - Answer columns `c` to `f` can be left blank, so a question can have 2 to 6 answers.
  - `correct` is the letter of the right answer.
  - `tags` are separated by `;`.
  - `image` is a file path; the image is copied into the bank.

**Saving:** the app writes the YAML in a stable, tidy form (consistent key order and plain-string wrong answers), so the changes in Git stay small and readable.

### 7. Testing

- **`bank_format`:** unit tests for parsing both answer forms, every validation rule, the `--fix-ids` option, and a round trip in which writing a file and reading it back gives the same bank.
- **Learner logic:** unit tests for picking questions (counts, nested sections, filters, never the same question twice), scoring (unanswered counts as wrong, pass mark inclusive), and the pause and resume timer, using an injected clock.
- **Update on the phone:** tests with a fake HTTP client. The same commit SHA means nothing is downloaded. A bank that fails validation keeps its old copy, while the valid banks in the same download still update. A push made outside the Windows app is picked up like any other.
- **Publishing:** tests against a temporary local bare Git repo used as the "remote", covering commit, push, an author clash, the block when validation fails, and that the token never appears in `.git/config`.
- **Screens:** widget tests for practice feedback and hints, mock tests having no hints or feedback, and pause and resume.
- **On the devices:** manual checks on the owner's Android phone over USB, and on Windows.

### 8. Later (designed for, not built)

- **iOS:** builds through a cloud macOS service (Codemagic or GitHub Actions), plus an Apple Developer account.
- **Play Store:** publishing there.
- **Other people's repos:** a list of several bank sources in settings, covering other people's repos, private repos with a token, and contributions through pull requests.
- **New modules:** calculators (Ohm's law, voltage drop, Zs), documents (GS38 and other HSE guidance), flashcards built from bank questions, and other visual aids.
- **Progress sync between devices.**

### 9. Smaller calls (Claude's, from the builder check)

- When a mock test's time runs out, it submits automatically; unanswered questions count as wrong.
- A paused session keeps the questions it started with, from its snapshots, even if the bank is updated while it is paused.
- In a mock test template, overlapping sections (a section and its child) never draw the same question twice.

## Left to the builder

- The state management pattern (Riverpod is suggested), the folder layout below `modules/mcq/`, and how screens are broken into widgets.
- The exact animations and spacing, as long as they stay inside the look and feel above.
- Package versions.
- How long a question ID is, as long as it's a short random string that won't clash, such as `q-` plus 8 hex characters.
