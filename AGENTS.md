# Lectrical Learn — notes for AI assistants

Lectrical Learn is a Flutter app for learning with multiple-choice questions.
It is developed on Windows and used mostly on Android (iOS later).

- **Windows** build: includes the **Author** area, where question banks are written and published.
- **Android/iOS** builds: the learner app (practice, mock tests, progress).
- Question banks are YAML files in a separate public repo
  (`github.com/lectrical/question-banks`), with their own `AGENTS.md`.

Design: `docs/superpowers/specs/2026-11-29-lectrical-learn-design.md`
Build plan: `docs/superpowers/plans/2026-11-29-lectrical-learn-v1.md`

## Layout

```
packages/bank_format/   pure Dart: bank models, YAML parsing, validation, writer, CLI
packages/reference_books/  pure Dart: reading scanned reference books (BS 7671) into
                        checked text, then regulations; OCR tools and helper briefs in tool/
lib/core/               app shell: themes, router, settings, home screen
lib/core/widgets/       shared forui building blocks (page, cards, dialogs, menus)
lib/modules/            learning modules (one folder each) + registry.dart
lib/modules/mcq/        the multiple-choice module
  data/                 banks on disk, phone updates, progress database, answer log
  engine/               pure logic: picking questions, timer, scoring
  tags/                 topics, skills and stats tags, and how choices combine
  learn/                learner screens
  author/               Windows-only editor and publishing
```

## Adding a learning module

1. Create `lib/modules/<name>/` with a class extending `LearningModule`
   (`lib/modules/module.dart`). Its routes start with `/<id>`.
2. Add one line to the `modules` list in `lib/modules/registry.dart`.

Modules never import each other's internals. They may read the
`bank_format` models (for example, flashcards built from bank questions).

## Tags

Learners find questions with tags. Every kind of tag becomes a plain `Tag` (id, title,
question ids) in `lib/modules/mcq/tags/`; the Practise screen treats them all the same.

- **Topics and skills** come from lists in `bank.yaml`; questions name their ids in `tags`.
- **Places in the book** are Part → chapter → section tags (`book_tags.dart`), from each
  question's place. Practise chooses one place at a time (`TagChoices.choosePlace`), then narrows
  by topic and stats inside it, showing only what's in that place.
- **Stats tags** are worked out from the learner's answers. Each is one rule in `statsRules`
  (`stats_tags.dart`). To add one, add an entry there and a test.
- A whole new kind of tag is a `TagSource` added to `tagSources` in `tag.dart`.
- `TagChoices` combines the choices. Its rule: choices never leave the learner with no questions.
- **Labels** are the author's own notes. Never show them to learners. `claude-draft` marks a
  question Claude wrote that the owner hasn't checked ("Unchecked drafts" and "Mark checked" in
  the Author area).
- **Weights and shares** (`bank.yaml`): a topic's `weight` (1–5, default 3) and a top-level
  section's `share` (%) decide how often questions come up (`engine/selection.dart`). The Author
  area sets both, shows the checked regulation beside a question (Settings → Publishing), and
  shows which regulations have questions ("Question coverage" in a bank's menu).
- **Further learning** links (`further` on a question) open only through `openFurtherLink`
  (`lib/core/links.dart`), which refuses anything but plain https.
- **Where to look** (`bank.yaml` `book` and `guide`, a question's `find`): `book` outlines the
  Parts, chapters and sections, with places that get mixed up (`confused_with`); `guide` holds
  rules for telling them apart (the learner's "How the book is laid out"); `find` says how to find
  a question's answer (key words, why here, not here, index word). A question's place comes from
  its reference (`placeOf` in `bank_format`). Practice can ask the chapter and section before the
  answers (`engine/place_choices.dart`); mock tests never do. A paper with `order: exam` and
  `mix_from` runs in book order up to that section, then mixed, as the real test does.
- Every figure about past answers comes from `AnswerLog` (`data/answer_log.dart`). Don't
  query answers anywhere else, so screens can't disagree.

## Looking things up in BS 7671

The checked text of BS 7671 (A2:2022+A3:2024) is in `reference-materials/`. Use it, never
memory, for any fact about the regulations. Git ignores the folder, so it exists only in the
owner's main checkout (`C:\git\lectrical\learn`), not in a fresh clone or a git worktree.
If it isn't there, say so.

| You want | Look in |
|---|---|
| A regulation | `BS 7671.regs/`: one file per chapter (`41.md`), per section in Part 7 (`701.md`). Search for its heading, like `## 411.3.3` |
| A definition | `BS 7671.regs/part-2-definitions.md` |
| Where a table, figure or appendix is | `BS 7671.regs/index.json` (large: search it) |
| An appendix table, or a page as printed | `BS 7671.checked/page-NNN.md`, where NNN is the scan page the index gives. The index may also give the page that only lists it |
| Whether odd wording is the book's own slip | `BS 7671 printed slips.md` |

Search these files rather than reading them whole. To draft questions in batches, read
`reference-materials/drafting/README.md` first.

## Commands (PowerShell, from the repo root)

- Run on Windows: `flutter run -d windows`
- Run on the connected phone: `flutter run`
- App tests: `flutter test`
- Bank format tests: `cd packages/bank_format; dart test`
- Reference books tests: `cd packages/reference_books; dart test`
- Reference books, from `packages/reference_books` (see `tool/README.md` for the OCR first):
  `dart run reference_books:combine`, `compare_numbers`, `report`, then `index_book`
- Drafting questions, from `packages/reference_books` (see `tool/README.md` "Drafting questions"):
  `question_targets`, then `coverage`; after each batch, the validator, `copy_check` and `coverage`
- Checking "How to find it" index words, from `packages/reference_books`: `find_check <bank folder>`
- Regenerate the database code: `dart run build_runner build --delete-conflicting-outputs`
- Release APK: `flutter build apk --release`
- Release Windows build: `flutter build windows --release`

The owner keeps Windows Developer Mode off, so don't suggest turning it on. Windows builds and
runs need a PowerShell terminal opened as administrator, or Flutter stops with "requires symlink
support". If your terminal isn't elevated, give the owner the command to run.

GitHub runs the analyser and every test on each push (`.github/workflows/tests.yml`, on
Windows). A red cross by a commit means something failed; fix it before building an APK.

`.github/workflows/security.yml` checks the workflows (zizmor, actionlint), every push for
tokens (TruffleHog) and the packages for known holes (OSV-Scanner), also weekly. Pin every
third-party step to a full commit with its version in a comment; Dependabot keeps them current.

## Rules

- Keep code plain and readable; the owner maintains it. Drift is the only code generation.
- UK English only: on screen, in docs, comments, test names, commit messages and the names
  we choose (colour, practise as a verb, practice as a noun, organise, licence as a noun,
  centre, metre). Names that belong to Flutter or packages (`Color`, `center`) stay as they are.
- Build screens with forui (`package:forui/forui.dart`): `AppPage`, `AppCard` and the other
  shared widgets in `lib/core/widgets/`, and `confirmDialog`/`textDialog` for dialogs.
  `test/core/no_material_test.dart` fails if a Material widget creeps back in.
- Colours come from the chosen theme's palette (`lib/core/palette.dart`), read with
  `context.colours`. Themes are listed in `lib/core/themes.dart` (Aura's are in `aura.dart`);
  to add one, add it to that list with its light and dark colours.
  Every text colour must stay readable: `test/core/themes_test.dart` checks 4.5:1 contrast.
  In every theme right is green, wrong is red, flags are amber and hints are blue.
  A theme taken from elsewhere needs its licence in `assets/licences/`, shown by
  `lib/core/theme_credits_screen.dart`. No themes named after other companies.
- Use colour and tone to separate things. Areas that do different jobs differ in shade
  (`deepShade`, `midShade`, `background`), and a group of related things sits in its own
  `AreaBox` (`lib/core/widgets/area_box.dart`) with a heading. Neighbouring boxes never share
  a colour, and colour is never the only clue. Green, red, amber and blue are kept for right,
  wrong, flag and hint, so boxes use the `Area` colours. On learner screens each colour means
  one thing:

  | Colour | Means |
  |---|---|
  | Green | right (answers, rings, Pass) |
  | Red | wrong (answers, rings, Fail) |
  | Amber (`flag`) | flags and warnings: mock flags, bookmarks, low time, time's up |
  | Blue (`hint`) | hints |
  | `primary` | what's chosen, ticks, buttons, the selected tab, answered but unmarked in a mock |
  | `Area.slate` | places in the book: Where in the book, Finding your way, Where you went wrong |
  | `Area.coral` | topics (and skills) |
  | `Area.pink` | you: Your stats, your tests (mock tests on Progress, practice papers) |

  `Area.violet` isn't used on learner screens (it matches `primary` in Aura). Groups with none
  of these meanings, like Settings, sit in a `ShadeBox`, alternating `midShade` and `deepShade`.
- Progress is always the answer ring (`AnswerRing`), never a bar: `test/core/no_bars_test.dart`
  enforces it. A number in a ring always means % right, rounded down; "–" means nothing tried.
  Its figures come from `AnswerLog` (`tally`), or from one session's items (`AnswerTally.ofItems`).
- Corners are very slightly rounded: never sharp, never round. Use `corners` /
  `cornerRadius` (4 px) from `lib/core/app_theme.dart`, never your own
  `BorderRadius.circular(...)`. Circles (dots, letter badges, radio buttons) stay circles.
  `test/core/corners_test.dart` enforces this.
- Every learner screen is listed in `test/core/accessibility_test.dart`, which runs Flutter's
  checks (48×48 tap targets, labels on tappable things, text contrast) in every theme, light and dark.
  Add new screens there. Popups must close by tap outside, back gesture and swipe
  (`test/core/popups_test.dart`).
- Material is only plumbing (`MaterialApp`, and packages that need it). Import it from
  `package:material_ui/material_ui.dart`, never `package:flutter/material.dart` (deprecated since Flutter 3.47).
- Write a failing test first, then the code.
- Reference books (BS 7671 PDFs) and everything made from them (page pictures, OCR text,
  checked pages, `.regs`) stay in `reference-materials/` and are never committed: they're
  copyrighted. Tests use made-up text. Questions follow the checked text, in our own words.
- Errors the app doesn't handle are kept by `ErrorLog` (`lib/core/error_log.dart`) and shown in
  Settings → Error log. Nothing is sent anywhere; don't add a crash-reporting service.
- Use only plugins that support Android, iOS and Windows, or keep a Windows-only
  plugin inside `lib/modules/mcq/author/`.
- **Access tokens: security comes first.** Never put a token in a file, a log, a URL,
  git's arguments or config, or anything shown on screen. In particular:
  - Tokens live only in `SecretStore` (platform secure storage); `writeToken` refuses
    anything not shaped like a GitHub token (`isGitHubToken` in `lib/core/secrets.dart`).
  - Type tokens only into `SecretField` (hidden, never learned or suggested by the keyboard).
  - A token is only sent to GitHub over https: `isSafeGitHubRemote` for git,
    `BankUpdater.authHeaderFor` for downloads. Anywhere else gets no token.
  - Check repo names, branches and URLs with `isSafeRepoSlug`, `isSafeBranch` and
    `publishUrlProblem` before use; a URL with credentials in it is refused.
  - Pass anything from git or GitHub through `redactSecrets` before showing it.
  - The Android token store is excluded from backups (`res/xml/*_rules.xml`).
  - Tests in `test/core/secrets_test.dart`, `token_fields_test.dart`,
    `android_backup_test.dart` and the publisher/updater tests pin all of this.
