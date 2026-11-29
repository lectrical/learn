# Lectrical Learn v1 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a Flutter app for learning with multiple-choice questions. The question banks are YAML files kept in a public GitHub repo. On Windows the app is where those banks are written and published; on Android it is where they are studied, in practice and mock-test modes. The app is built so that more learning modules can be added later.

**Architecture:** A pure-Dart package, `packages/bank_format`, owns the bank file format: models, parsing, validation, a stable writer, content hashing and a command-line validator. The Flutter app at the repo root depends on that package. It builds its home screen and routes from a registry of modules, and MCQ is the first module.
- **Learner side:** works on in-memory banks loaded from files. Progress is stored in Drift (SQLite).
- **Author side (Windows only):** edits the YAML files in a local clone of the banks repo, and publishes with the system `git`.
- **Phone:** pulls updates from GitHub by commit SHA.

**Tech Stack:** Flutter (stable), Dart.
- In `bank_format`: `yaml`, `crypto`, `path`, `args`, `archive`.
- In the app: `flutter_riverpod` (plain providers, no codegen), `go_router`, `drift`, `drift_flutter`, `drift_dev`/`build_runner`, `path_provider`, `shared_preferences`, `flutter_secure_storage`, `http`, `archive`, `flutter_markdown`, `fl_chart`, `share_plus`, `file_picker`, `desktop_drop`, `image`, `csv`, `uuid`.

**Spec:** `docs/superpowers/specs/2026-11-29-lectrical-learn-design.md`

## Global Constraints

- One Flutter codebase. The Author area is available only where `Platform.isWindows`, and that check lives only in the module registry and `McqModule`. Use only plugins that support Android, iOS and Windows, or keep a Windows-only plugin inside `modules/mcq/author/`.
- The bank format is exactly as in the spec, section 1. The same validation runs in the CLI, the Windows editor, the publish gate and the phone updater.
- Question IDs are `q-` followed by 8 lowercase hex characters. An ID is never changed or reused once it exists.
- Each question has 2 to 6 answers, with exactly one correct. Images must be PNG, JPG or WebP and no more than 1 MB. Bank IDs and section IDs are lowercase-kebab (`^[a-z0-9]+(-[a-z0-9]+)*$`).
- Hints appear only in practice mode, never in mock tests.
- Green ✓ for correct and red ✗ for wrong, always with both an icon and a text label. Answer cards are at least 56 px tall.
- The timer never runs while a session is paused, in the background or closed.
- An access token is never written to `.git/config`, a remote URL, logs, the repo or `shared_preferences`. Tokens live only in `flutter_secure_storage`.
- Never force-push.
- Every Android build, debug and release, is signed with the same upload key. Package id `com.lectrical.learn`, Dart package `lectrical_learn`, display name "Lectrical Learn".
- Keep the code plain and readable, because the owner will maintain it. Drift is the only code generation.
- Run commands from `C:\git\lectrical\learn` in PowerShell. Work on the branch `feature/lectrical-learn-v1`.
- Copyright: the sample content cites regulation numbers only. It never copies BS 7671 text.

## Review Focus

1. **A bank file with a YAML syntax error,** for example one left half-edited by an AI or by hand. The Windows app shows `file:line — YAML error: …` for that bank and still loads every other bank. The phone keeps its old copy of that bank and updates the rest. Tests: Task 2 `yaml syntax error reports file and line`; Task 11 `invalid bank keeps old copy`.
2. **A bank update removes or rewords a question the learner has history for.** Past results show the snapshot, and the removed question is left out of the coverage stats without crashing. Tests: Task 7 `stats ignore questions no longer in bank`; Task 8 `results render from snapshot after bank change`.
3. **The app is killed or sent to the background mid-session.** When it comes back, the session is paused at the same question, and the time used hasn't moved on. Tests: Task 6 `elapsed does not advance while paused`; Task 7 `active session found on launch is paused`.
4. **Publishing after someone else pushed to the banks repo,** for example an AI assistant. If there's no clash it rebases and pushes; if there's a clash it shows the clash message and leaves the remote untouched. The token never ends up in `.git/config`. Tests: Task 14 `publish rebases onto remote change`, `conflict leaves remote untouched`, `token never written to git config`.
5. **Fewer questions are available than asked for, or none.** Setup screens show "Only N available — the session will have N questions", or turn Start off with "No questions match these choices". Tests: Task 6 shortfall tests; Task 8 `start disabled when nothing matches`.

---

## File Structure

```
packages/bank_format/
  pubspec.yaml
  lib/bank_format.dart              exports
  lib/src/models.dart               Bank, BankMeta, SectionDef, Question, Answer, TestTemplate, TestSection
  lib/src/source.dart               BankFileSource, DirectorySource, MemorySource
  lib/src/issue.dart                Issue
  lib/src/parser.dart               loadBank, loadBanksRepo
  lib/src/validator.dart            validateBank
  lib/src/writer.dart               writeBankYaml, writeSectionYaml, writeTestsYaml
  lib/src/ids.dart                  newQuestionId, isValidQuestionId, slugify
  lib/src/hash.dart                 bankContentHash
  lib/src/fix_ids.dart              fixIds
  bin/validate.dart                 CLI
  test/...
lib/
  main.dart
  core/app.dart                     LectricalApp (theme + router)
  core/theme.dart                   light/dark themes, AnswerColours extension
  core/router.dart                  builds GoRouter from registry
  core/clock.dart                   clockProvider
  core/settings.dart                SettingsRepository (prefs + secure storage)
  modules/module.dart               LearningModule
  modules/registry.dart             modules list, availableModules()
  modules/mcq/mcq_module.dart
  modules/mcq/data/bank_store.dart          installed banks on disk, starter install, load
  modules/mcq/data/bank_updater.dart        phone update from GitHub
  modules/mcq/data/progress_db.dart         Drift tables + DB
  modules/mcq/data/session_repository.dart
  modules/mcq/data/stats_repository.dart
  modules/mcq/data/progress_backup.dart
  modules/mcq/engine/selection.dart         pure: pick questions
  modules/mcq/engine/session_clock.dart     pure: elapsed/remaining with pause
  modules/mcq/engine/scoring.dart           pure
  modules/mcq/engine/snapshot.dart          QuestionSnapshot
  modules/mcq/learn/...                     screens (home, bank, setup, session, results, progress, settings)
  modules/mcq/learn/widgets/...             answer_card, question_image, hint_panel, question_grid
  modules/mcq/author/bank_editor.dart       file operations on a bank folder
  modules/mcq/author/csv_import.dart
  modules/mcq/author/image_import.dart
  modules/mcq/author/git_publisher.dart     GitRunner + GitPublisher
  modules/mcq/author/...                    screens (author shell, tree, list, editor, preview, tests, bank settings, publish, publishing settings)
assets/starter_banks.zip
tool/pack_starter.dart              zips banks/ from a banks repo folder into assets/starter_banks.zip
AGENTS.md, CLAUDE.md, GEMINI.md, README.md
```

---

### Task 1: Toolchain, scaffold, signing, module shell

The owner has to click through some steps. Stop and ask at each installer, at each password prompt and at the phone.

**Files:**
- Create:
  - the Flutter project at the repo root;
  - `lib/main.dart`, `lib/core/app.dart`, `lib/core/theme.dart`, `lib/core/router.dart`, `lib/core/clock.dart`;
  - `lib/modules/module.dart`, `lib/modules/registry.dart`, `lib/modules/mcq/mcq_module.dart` (placeholder tile);
  - `test/modules/registry_test.dart`;
  - `AGENTS.md`, `CLAUDE.md` (`@AGENTS.md`), `GEMINI.md` (points to AGENTS.md);
  - the signing setup in `android/app/build.gradle.kts`, and `android/key.properties` (gitignored).

**Interfaces:**
- Produces:
  - `abstract class LearningModule { String get id; String get title; IconData get icon; Color get colour; bool get availableOnThisPlatform; List<RouteBase> get routes; Widget homeTile(BuildContext context); Widget? settingsSection(BuildContext context) => null; }`
  - `const List<LearningModule> modules = [McqModule()];` and `List<LearningModule> availableModules()` in `registry.dart`
  - `GoRouter buildRouter(List<LearningModule> modules)`. The route `/` is the home screen, which shows each module's `homeTile`.
  - `final clockProvider = Provider<DateTime Function()>((_) => DateTime.now);`
  - `ThemeData lightTheme(Color seed)`, `ThemeData darkTheme(Color seed)`. The seed is `Color(0xFFF5A623)`.
  - `extension AnswerColours on ColorScheme { Color get correct; Color get onCorrect; Color get wrong; Color get onWrong; }`. Green is `Color(0xFF2E7D32)` and red is `Color(0xFFC62828)`, with lighter tones in dark mode.

- [ ] **Step 1: Install tools (owner).** Install the Flutter SDK (stable) to `C:\dev\flutter` and add `C:\dev\flutter\bin` to the user PATH. Then VS Code with the Flutter and Dart extensions, and Android Studio. In Android Studio's SDK Manager, add the Android SDK command-line tools. In the Visual Studio Installer, add the "Desktop development with C++" workload.
- [ ] **Step 2:** Run `flutter doctor --android-licenses` (the owner answers in a terminal tab), then `flutter doctor`. Expected: ✓ for Flutter, Android toolchain, Visual Studio and Windows.
- [ ] **Step 3: Phone (owner).** Turn on Developer options and USB debugging, plug the phone in and accept the prompt. Run `flutter devices`. Expected: the phone and `Windows (desktop)` are both listed.
- [ ] **Step 4:** Run `git checkout -b feature/lectrical-learn-v1`. Run `flutter create --org com.lectrical --project-name lectrical_learn --platforms android,ios,windows .`. Including `ios` keeps the iOS project in step even though it isn't built in v1. Set the display name to "Lectrical Learn" on all three platforms. Add the app packages from the Tech Stack.
- [ ] **Step 5: Upload key.** Run `keytool -genkey -v -keystore $env:USERPROFILE\.lectrical\upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload`. The owner chooses and types the password. Write `android/key.properties` (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`) and add it to `.gitignore`. In `build.gradle.kts`, set up `signingConfigs.create("upload")` and use it for both `debug` and `release`. Tell the owner to back up the `.jks` file and its password.
- [ ] **Step 6: Write a failing test.**

```dart
test('MCQ module registered and available on this platform', () {
  expect(modules.map((m) => m.id), contains('mcq'));
  expect(availableModules().map((m) => m.id), contains('mcq'));
});
testWidgets('home shows a tile for each available module', (tester) async {
  await tester.pumpWidget(const ProviderScope(child: LectricalApp()));
  await tester.pumpAndSettle();
  expect(find.text('Multiple choice'), findsOneWidget);
});
```

- [ ] **Step 7:** Implement the module shell, the router, the themes and `McqModule`. Its tile title is "Multiple choice" and its icon is `Icons.quiz`. Write the app repo's `AGENTS.md`: the architecture (this File Structure, in short), how to add a module (a folder plus one line in `registry.dart`), and the commands (`flutter run`, `flutter test`, `dart test` in `packages/bank_format`, `dart run build_runner build --delete-conflicting-outputs`, `flutter build apk --release`).
- [ ] **Step 8:** Run `flutter test`. Expected: PASS. Run `flutter run -d windows` and `flutter run` on the phone. Expected: the home screen shows the tile.
- [ ] **Step 9: Commit:** `chore: scaffold app with module registry and shared signing key`. Check that `key.properties` isn't staged.

### Task 2: `bank_format` — models, parsing, validation

**Files:**
- Create: `packages/bank_format/` (`pubspec.yaml`, plus `lib/src/models.dart`, `source.dart`, `issue.dart`, `parser.dart`, `validator.dart`, `ids.dart`, and `lib/bank_format.dart`); `test/parser_test.dart`, `test/validator_test.dart`, and `test/fixtures/good_repo/...`
- Modify: the root `pubspec.yaml` (`bank_format: {path: packages/bank_format}`)

**Interfaces:**
- Produces:
  - `class Answer { final String text; final bool correct; }`
  - `class Question { final String id; final String sectionId; final String question; final String? image; final List<Answer> answers; final bool keepOrder; final String? hint; final String? explanation; final String? reference; final int? difficulty; final List<String> tags; Answer get correctAnswer; }`
  - `class SectionDef { final String id; final String title; final String? file; final List<SectionDef> children; }`
  - `class BankMeta { final String id, title; final String? description; final String colour; final String icon; final List<String> authors; final String? licence; }`. `colour` defaults to `#F5A623` and `icon` to `quiz`.
  - `class TestSection { final String sectionId; final int count; }`
  - `class TestTemplate { final String id, title; final int timeLimitMinutes, passMarkPercent; final List<TestSection> sections; }`
  - `class Bank { final BankMeta meta; final List<SectionDef> sections; final Map<String, List<Question>> questionsBySection; final List<TestTemplate> tests; final String folder; }` with `Iterable<Question> get allQuestions`, `Question? questionById(String id)`, `Set<String> sectionAndDescendants(String sectionId)`, `SectionDef? sectionById(String id)`, and `List<SectionDef> get flatSections` (depth-first, in display order).
  - `class Issue { final String file; final int? line; final String message; String toString() => line == null ? '$file — $message' : '$file:$line — $message'; }`. `file` is relative to the repo root.
  - `abstract class BankFileSource { Future<String?> readText(String path); Future<int?> sizeOf(String path); Future<List<String>> listFiles(String dir); }`. Paths use `/`. Implemented by `DirectorySource(String rootPath)` and `MemorySource(Map<String, List<int>> files)`.
  - `class LoadResult { final String folder; final Bank? bank; final List<Issue> issues; bool get isValid => bank != null && issues.isEmpty; }`
  - `Future<LoadResult> loadBank(BankFileSource repo, String folder)`. `folder` looks like `banks/bs7671`. Returns `bank: null` only if `bank.yaml` can't be parsed. Otherwise it returns the bank, together with all the issues found.
  - `Future<List<LoadResult>> loadBanksRepo(BankFileSource repo)` loads every `banks/*/bank.yaml`.
  - `bool isValidQuestionId(String id)`, `bool isKebab(String s)`.
- These are the exact validation messages, which later tasks and tests rely on:
  - `YAML error: <parser message>` (with the line)
  - `Missing field: <name>`
  - `Bank id must be lowercase-kebab: <id>`
  - `Section id must be lowercase-kebab: <id>`
  - `Duplicate section id: <id>`
  - `Section file not found: <path>`
  - `Section file says "<x>" but bank.yaml expects "<y>"`
  - `Question has no id (run with --fix-ids)`
  - `Invalid question id: <id>`
  - `Duplicate question id <id> (also in <file>)`
  - `Question text is empty`
  - `Needs at least 2 answers`
  - `No more than 6 answers`
  - `An answer is empty`
  - `Needs exactly one correct answer (found <n>)`
  - `Difficulty must be 1, 2 or 3`
  - `Image not found: <path>`
  - `Image must be PNG, JPG or WebP: <path>`
  - `Image is over 1 MB: <path>`
  - `Test "<id>": unknown section "<s>"`
  - `Test "<id>": count must be at least 1`
  - `Test "<id>": time limit must be 1–600 minutes`
  - `Test "<id>": pass mark must be 1–100%`

- [ ] **Step 1: Write failing tests.**
  - The spec's example bank, copied as the fixture, parses. Its answers come out as `[0.2 s ✗, 0.4 s ✓, 1 s ✗, 5 s ✗]`.
  - `sectionAndDescendants('part-4') == {'part-4', 'part-4-ads'}`.
  - One test for each message above, made by changing the fixture in a `MemorySource`.
  - `yaml syntax error reports file and line`: a section file whose 3rd line has bad indentation gives an issue with `line == 3` that starts with `YAML error:`, and the other banks in the repo still load.

```dart
test('two correct answers rejected', () async {
  final r = await loadBank(withSection(answers: '- {text: a, correct: true}\n- {text: b, correct: true}'), 'banks/demo');
  expect(r.issues.map((i) => i.message), contains('Needs exactly one correct answer (found 2)'));
});
```

- [ ] **Step 2:** Run `dart test` in `packages/bank_format`. Expected: FAIL.
- [ ] **Step 3:** Implement it. Use `loadYamlNode` so that line numbers are available (`span.start.line + 1`).
- [ ] **Step 4:** Run `dart test`. Expected: PASS.
- [ ] **Step 5: Commit:** `feat(bank_format): models, parser and validation`.

### Task 3: `bank_format` — writer, IDs, hash, CLI

**Files:**
- Create: `lib/src/writer.dart`, `lib/src/hash.dart`, `lib/src/fix_ids.dart`, `bin/validate.dart`; `test/writer_test.dart`, `test/hash_test.dart`, `test/cli_test.dart`
- Modify: `lib/src/ids.dart`

**Interfaces:**
- Produces:
  - `String newQuestionId([Random? random])`, which gives `q-` and 8 hex characters.
  - `String slugify(String title, Set<String> taken)`. Lowercase-kebab, appending `-2`, `-3`, … if the name is already taken.
  - `String writeBankYaml(BankMeta meta, List<SectionDef> sections)`
  - `String writeSectionYaml(String sectionId, List<Question> questions)`
  - `String writeTestsYaml(List<TestTemplate> tests)`
  - `Future<String> bankContentHash(BankFileSource repo, String folder)`. Hex SHA-256 over the bank's files, sorted by path, as `path\n` + bytes + `\n`.
  - `Future<int> fixIds(String repoPath)`. Adds a fresh ID to every question that has none, rewriting only the files it changes with `writeSectionYaml`, and returns how many it added.
  - CLI: `dart run bank_format:validate <repo> [--fix-ids]`. It prints each `Issue` on its own line, then `N bank(s), M question(s), K problem(s)`. The exit code is 0 if there are no problems and 1 otherwise.
- **Writer rules:**
  - Keys come in the order used in the spec examples.
  - Optional fields are left out when null or empty. `keep_order` is written only when it is true.
  - A wrong answer is written as a plain string, and the correct answer as `text:` plus `correct: true`.
  - Multi-line text uses a `|` block. A string is quoted with `"…"` when it is empty, starts or ends with a space, starts with any of ``- ? : , [ ] { } # & * ! | > ' " % @ ` ``, contains `: ` or ` #`, or looks like a number, bool or null.
  - Indent with 2 spaces and end with a newline.

- [ ] **Step 1: Write failing tests:**
  - `round trip`: for every question in the fixture, `parse(write(x)) == x`.
  - `writer is stable`: writing twice gives the same bytes.
  - `quotes risky strings`: answers `yes`, `0.4`, `- 5`, `a: b` and `#3` all round-trip as strings.
  - `hash changes when an image changes` and `hash ignores files outside the bank`.
  - `fixIds adds ids and leaves existing ones`.
  - `cli exits 1 and prints file:line`: run `Process.run('dart', ['run', 'bin/validate.dart', fixtureBad])`.
- [ ] **Step 2:** Run `dart test`. Expected: FAIL.
- [ ] **Step 3:** Implement it.
- [ ] **Step 4:** Run `dart test`. Expected: PASS.
- [ ] **Step 5: Commit:** `feat(bank_format): stable writer, ids, content hash and validate CLI`.

### Task 4: Banks repo, sample bank, AI instructions, starter copy

This is an outward-facing step. **Ask the owner before creating the GitHub repo.**

**Files (banks repo, cloned at `Documents\Lectrical\question-banks`):**
- `README.md`, `AGENTS.md`, `CLAUDE.md` (`@AGENTS.md`), `GEMINI.md`, `schema/bank.schema.json`, `schema/section.schema.json`, `schema/tests.schema.json`, `.github/workflows/validate.yml`
- `banks/sample-electrical/bank.yaml`, `tests.yaml`, `sections/*.yaml`, `images/*.png`

**Files (app repo):**
- `tool/pack_starter.dart`, `assets/starter_banks.zip`; modify `pubspec.yaml` (assets)

- [ ] **Step 1: Owner go-ahead.** Ask: "Create the public repo `lectrical/question-banks` with the GitHub CLI now?" Only after a yes: run `gh auth status`, and if it isn't signed in, have the owner run `gh auth login` themselves. Then run `gh repo create lectrical/question-banks --public --description "Question banks for Lectrical Learn"` and clone it to `$env:USERPROFILE\Documents\Lectrical\question-banks`. Set `user.name` to `lectrical` and `user.email` to `14344693+lectrical@users.noreply.github.com` locally in that clone.
- [ ] **Step 2: Sample bank `sample-electrical`** ("Electrical sample bank", colour `#F5A623`, licence `CC-BY-4.0`, author `lectrical`).
  - **Sections:** `bs7671` → `bs7671-part-4` and `bs7671-part-6`; `inspection-testing` → `it-safe-isolation` and `it-test-sequence`.
  - **About 15 questions in total,** each with an explanation and a reference. At least 4 have hints. At least one has an image: draw a simple PNG under 100 KB (for example a schematic of a test-lamp proving unit), using the `image` package from a throwaway script in the scratchpad. One question uses `keep_order: true`.
  - **`tests.yaml`:** one test, `sample-mock` (10 questions over two sections, 15 minutes, pass mark 60%).
  - **Content rule:** cite regulation numbers only, and never quote BS 7671 text.
- [ ] **Step 3: `AGENTS.md`.** Cover:
  - the format, with the spec's examples and the rules;
  - "never change or reuse an `id`; new questions get IDs via `dart run bank_format:validate . --fix-ids`";
  - how to run the validator: `dart pub global activate --source git https://github.com/lectrical/learn --git-path packages/bank_format`, then `dart pub global run bank_format:validate .`;
  - writing guidelines: one correct answer, believable wrong answers, an explanation that teaches why, and a hint that nudges without giving the answer away;
  - the copyright rule;
  - "always validate before committing".

  Write the JSON Schemas so they match the Task 2 rules.
- [ ] **Step 4: `validate.yml`.** Runs on push and pull requests: `dart-lang/setup-dart`, activate `bank_format` from git as above, then run validate. The app repo's `bank_format` must be on GitHub's `main` for this to work, so leave the workflow file in place and note in the README that it goes green once the app repo is pushed and merged.
- [ ] **Step 5: Validate locally.** Run `Push-Location packages/bank_format; dart run bank_format:validate $env:USERPROFILE\Documents\Lectrical\question-banks; Pop-Location`. Expected: `1 bank(s), 15 question(s), 0 problem(s)`, with exit code 0.
- [ ] **Step 6: Starter copy.** Write `tool/pack_starter.dart <banks-repo>`, which zips `banks/**` into `assets/starter_banks.zip`. Run it and add the zip to the assets. A test checks that the zip loads with `MemorySource` and has no issues.
- [ ] **Step 7: Commit and push the banks repo,** after asking the owner. Message: `Add sample bank, AI instructions, schemas and validation workflow`. Commit the app repo with `feat: starter bank asset and pack tool`.

### Task 5: Settings and the bank store (loading banks in the app)

**Files:**
- Create: `lib/core/settings.dart`, `lib/modules/mcq/data/bank_store.dart`; `test/modules/mcq/data/bank_store_test.dart`

**Interfaces:**
- Produces:
  - `SettingsRepository` with:
    - **Learner settings:** `String banksRepo` (default `lectrical/question-banks`), `String banksBranch` (`main`), `ThemeMode themeMode`, `bool haptics` (true), `Set<String> hiddenBankIds`, `DateTime? lastUpdateCheck`, `String? installedSha`.
    - **Windows publishing settings:** `String publishRepoUrl` (`https://github.com/lectrical/question-banks.git`), `String publishBranch` (`main`), `String localBanksPath` (`<Documents>\Lectrical\question-banks`), `String authorName` (`lectrical`), `String authorEmail` (`14344693+lectrical@users.noreply.github.com`).
    - Each has a setter.
    - **Secrets:** `Future<String?> readToken(TokenKind kind)`, `Future<void> writeToken(TokenKind kind, String? value)`, with `enum TokenKind { phoneRead, publish }`, stored in `flutter_secure_storage`.
  - `final settingsProvider`
  - `BankStore`:
    - `BankStore({required Future<Directory> Function() root, required Future<List<int>> Function() starterZip, String? authorRepoPath})`. The provider passes `authorRepoPath` as `settings.localBanksPath` on Windows, and null everywhere else.
    - `Future<List<LoadResult>> load()`
      - **On Windows:** if `authorRepoPath` is set, exists and contains `banks/`, it loads from there through `DirectorySource`.
      - **Otherwise:** it loads from `<root>/banks`. If that folder is empty, it unzips `starterZip()` there first.
    - `Future<void> replaceBank(String folder, Map<String, List<int>> files)` replaces the files atomically: it writes to `<root>/banks-tmp/<id>` and then renames.
    - `Future<Map<String, String>> installedHashes()` and `saveHashes(...)`, kept in `<root>/bank_hashes.json`.
  - `final banksProvider = FutureProvider<List<Bank>>`, which returns valid banks only. `final bankIssuesProvider` gives the issues for each folder. `ref.invalidate(banksProvider)` reloads them.

- [ ] **Step 1: Write failing tests,** using a temp directory for `root` and the real starter zip bytes:
  - `first load installs starter bank`
  - `second load does not re-unzip`
  - `replaceBank swaps files`
  - `invalid bank is excluded from banksProvider but listed in issues`
- [ ] **Step 2:** Run `flutter test test/modules/mcq/data`. Expected: FAIL.
- [ ] **Step 3:** Implement it.
- [ ] **Step 4:** Run `flutter test`. Expected: PASS.
- [ ] **Step 5: Commit:** `feat: settings and bank store with starter install`.

### Task 6: Learner engine (pure logic)

**Files:**
- Create: `lib/modules/mcq/engine/selection.dart`, `session_clock.dart`, `scoring.dart`, `snapshot.dart`, and a matching `test/modules/mcq/engine/*_test.dart` for each

**Interfaces:**
- Produces:
  - `class QuestionSnapshot { bankId, questionId, sectionId, question, image?, hint?, explanation?, reference?, List<String> answers /* display order */, int correctIndex; toJson(); fromJson(); }`
  - `QuestionSnapshot snapshotOf(String bankId, Question q, Random random)`. Shuffles the answers unless `keepOrder` is set.
  - `class QuestionFilter { Set<String> sectionIds /* already expanded */; bool onlyUnanswered; bool onlyWrongLastTime; bool onlyBookmarked; Set<int> difficulties /* empty = any */; Set<String> tags /* empty = any; matches any */; }`
  - `class LearnerHistory { Set<String> answered; Set<String> wrongLastTime; Set<String> bookmarked; }`, keyed by question ID.
  - `class SectionRequest { final String? sectionId; final Set<String> sectionIds; final int? count /* null = all */; }`
  - `class Picked { final Question question; final String? sectionId; }`
  - `class Shortfall { final String? sectionId; final int requested; final int available; }`
  - `class PickResult { final List<Picked> picked; final List<Shortfall> shortfalls; }`
  - `PickResult pickQuestions(Bank bank, List<SectionRequest> requests, {QuestionFilter? filter, LearnerHistory? history, bool random = true, Random? rng})`
    - Requests are processed in order, and a question already picked is never picked again.
    - `random: false` keeps the bank's order: depth-first through the sections, then file order.
    - `Picked.sectionId` is `request.sectionId ?? question.sectionId`. Mock templates are grouped by their template section, and practice by each question's own section.
  - `class SessionClock { final Duration elapsedBefore; final DateTime? runningSince; final Duration? limit; }` with:
    - `Duration elapsed(DateTime now)`
    - `Duration? remaining(DateTime now)`, clamped at zero
    - `bool expired(DateTime now)`
    - `SessionClock pause(DateTime now)` and `SessionClock resume(DateTime now)`
  - `class SectionScore { int correct, total; double get percent; }`
  - `class Score { int correct, total; double percent /* 1 dp */; bool? passed; Map<String?, SectionScore> bySection; int hintsUsed; }`
  - `Score score(List<({bool? isCorrect, String? sectionId, bool hintUsed})> items, {int? passMarkPercent})`. Unanswered counts as wrong. The pass mark is inclusive: `passed` is `percent >= passMark`.

- [ ] **Step 1: Write failing tests:**
  - `overlapping requests never repeat`, using the fixture sections `part-4` and `part-4-ads`.
  - `shortfall when fewer available`.
  - `onlyWrongLastTime filter`, `tags filter matches any`, and `ordered mode keeps bank order`.
  - `keepOrder keeps answers in place` and `snapshot json round trip`.
  - `elapsed does not advance while paused`: start, run 60 s, pause, wait 1 h, resume, run 30 s, and `elapsed == 90 s`.
  - `remaining never negative`.
  - `unanswered counts wrong, pass mark inclusive`: 1 of 2 correct with a 50% pass mark passes.
- [ ] **Step 2:** Run `flutter test test/modules/mcq/engine`. Expected: FAIL.
- [ ] **Step 3:** Implement it.
- [ ] **Step 4:** Run the tests. Expected: PASS.
- [ ] **Step 5: Commit:** `feat: learner engine — selection, clock, scoring, snapshots`.

### Task 7: Progress database and sessions

**Files:**
- Create: `lib/modules/mcq/data/progress_db.dart`, `session_repository.dart`, `stats_repository.dart`; `test/modules/mcq/data/session_repository_test.dart`, `stats_repository_test.dart`

**Interfaces:**
- Produces:
  - **Drift tables:**
    - `Sessions`: `id` (TEXT UUID PK), `mode` (`'practice'`|`'mock'`), `bankId`, `testId?`, `title`, `createdAt`, `elapsedMs` (int), `runningSince?`, `limitSeconds?`, `passMarkPercent?`, `status` (`'active'`|`'paused'`|`'finished'`), `currentIndex`, `finishedAt?`, `scorePercent?`, `passed?`.
    - `SessionItems`: `id`, `sessionId`, `position`, `questionId`, `sectionId?`, `snapshotJson`, `chosenIndex?`, `isCorrect?`, `flagged` (bool), `hintUsed` (bool), `timeMs` (int).
    - `Bookmarks`: `bankId` and `questionId` (composite PK), `createdAt`.
    - `Reports`: `id`, `bankId`, `questionId`, `note`, `createdAt`.
    - `schemaVersion = 1`.
  - `enum SessionMode { practice, mock }`
  - `class SessionView { Session session; List<SessionItem> items; List<QuestionSnapshot> snapshots; SessionClock clock; }`
  - `SessionRepository(ProgressDb db, DateTime Function() now, Random rng)` with:
    - `Future<String> start({required SessionMode mode, required String bankId, String? testId, required String title, required List<Picked> picked, int? limitSeconds, int? passMarkPercent})`. Inserts the session and its items in one transaction, as `active` with `runningSince = now`. Throws `StateError('session-exists')` if that mode already has an active or paused session.
    - `Future<void> discard(String sessionId)`
    - `Future<SessionView> load(String id)`
    - `Future<void> answer(String itemId, int chosenIndex, {required int timeMs})`. In practice mode the answer is locked once given: a second call does nothing. In mock mode it can be changed.
    - `Future<void> useHint(String itemId)`. Throws `StateError('no-hints-in-mock')` for mock sessions.
    - `Future<void> setFlag(String itemId, bool flagged)`, `Future<void> setCurrentIndex(String sessionId, int index)`
    - `Future<void> pause(String id)` and `Future<void> resume(String id)` (using `SessionClock`)
    - `Future<Score> finish(String id)`. Idempotent.
    - `Future<SessionView?> findOpen(SessionMode mode)`
    - `Future<void> pauseAllActive()`. Called on app start and when the app is paused or detached. An active mock session whose time has expired is finished instead.
    - `Stream<List<Session>> watchFinished()`, newest first.
    - `Future<LearnerHistory> history(String bankId)`. Works from finished sessions only: `answered` is every question with a non-null `chosenIndex`, and `wrongLastTime` is decided by the latest finished item for each question, where `isCorrect != true` counts as wrong.
    - `toggleBookmark(bankId, questionId)` and `Stream<Set<String>> watchBookmarks(bankId)`
    - `addReport(...)`, `Stream<List<Report>> watchReports()`
  - `StatsRepository(ProgressDb db)` with:
    - `Future<BankStats> forBank(Bank bank)`
    - `class BankStats { int total; int seen; int everCorrect; double get coverage => total == 0 ? 0 : everCorrect / total; List<SectionStat> sections; List<SectionStat> weakest /* min 5 answers, lowest 3 */; }`
    - `class SectionStat { String sectionId; String title; int correct, answered; double get percent; }`
    - Only questions currently in the bank count, grouped by each question's current section.
  - Providers: `progressDbProvider`, `sessionRepositoryProvider`, `statsRepositoryProvider`.

- [ ] **Step 1: Write failing tests:**
  - `start rejects second open session per mode`.
  - `practice answer locks`, `mock answer can change`, and `useHint throws in mock`.
  - `active session found on launch is paused`: start, then call `pauseAllActive()`. The session's status is `paused`, `runningSince` is null, and `elapsedMs` covers only the time up to the pause.
  - `expired mock is finished by pauseAllActive`.
  - `finish scores unanswered as wrong`.
  - `history wrongLastTime uses latest`.
  - `stats ignore questions no longer in bank`: history includes `q-deadbeef`, the bank doesn't, and both `total` and `everCorrect` leave it out.
  - `weakest needs 5 answers`.
- [ ] **Step 2:** Run `dart run build_runner build --delete-conflicting-outputs`, then `flutter test test/modules/mcq/data`. Expected: FAIL.
- [ ] **Step 3:** Implement it. Call `pauseAllActive()` from `main()` before `runApp`, and from an `AppLifecycleListener` on `onPause` and `onDetach` (`onHide` on Windows).
- [ ] **Step 4:** Run `flutter test`. Expected: PASS.
- [ ] **Step 5: Commit:** `feat: progress database, sessions with pause/resume, stats`.

### Task 8: Learner UI — home, bank, practice, results

**Files:**
- Create, under `lib/modules/mcq/learn/`:
  - `mcq_home_screen.dart`, `bank_screen.dart`, `practice_setup_screen.dart`, `session_screen.dart`, `paused_screen.dart`, `results_screen.dart`, `review_screen.dart`;
  - `widgets/answer_card.dart`, `widgets/question_image.dart`, `widgets/hint_panel.dart`, `widgets/explanation_panel.dart`, `widgets/progress_ring.dart`;
  - `test/modules/mcq/learn/practice_flow_test.dart`, `results_test.dart`.
- Modify: `mcq_module.dart` (routes, and the home tile showing the continue card and bank count)

**Interfaces:**
- Consumes: `banksProvider`, `SessionRepository`, `StatsRepository`, `pickQuestions`, `score`, `SettingsRepository.haptics`.
- Produces:
  - **Routes:**
    - `/mcq` → MCQ home
    - `/mcq/bank/:bankId` → bank screen
    - `/mcq/bank/:bankId/practice` → practice setup (optional query `sections=a,b`, `filter=wrong|bookmarked`)
    - `/mcq/session/:id` → session screen
    - `/mcq/session/:id/results` → results
    - `/mcq/session/:id/review?wrong=1` → review
  - `enum AnswerState { idle, selected, correct, wrong, revealedCorrect }`
  - `AnswerCard({required String letter, required String text, required AnswerState state, VoidCallback? onTap})`. It is at least 56 px tall. `correct` and `revealedCorrect` use the green container with `Icons.check_circle` and the label "Correct". `wrong` uses the red container with `Icons.cancel` and the label "Your answer". Colour changes animate over 200 ms.
  - `QuestionImage({required String? path, required String bankFolder})` opens full screen with `InteractiveViewer`. If the file is missing it shows `Key('image-missing')` with the text "Image missing".

**Behaviour:**
- **MCQ home:** a continue card for each open session ("Resume practice — 7 of 20"). Bank cards are tinted with the bank's colour, each with a `ProgressRing` showing coverage and the question count. Quick actions: Practice, Mock test, Review mistakes. Review mistakes opens practice setup with `filter=wrong`.
- **Bank screen:** the section tree as cards, each with an accuracy bar, plus Practice and Mock test buttons. Tapping a section opens practice setup with that section ticked.
- **Practice setup:**
  - section checkboxes (ticking a parent ticks its children);
  - count chips (10, 20, 30, 50 and All; default 20);
  - order (Random or In order);
  - filters (Unanswered, Wrong last time, Bookmarked, difficulty chips, tag chips);
  - an optional timer (off, or 10, 20 or 30 minutes);
  - a live "N questions available" count, with shortfall text and Start turned off as in Review Focus 5;
  - if a practice session is already open: "You have a paused practice session. Discard it and start a new one?"
- **Session screen (practice):**
  - a top bar with the bank colour, "Question i of n", a linear progress bar, the timer if one is set, and a Pause button;
  - the question text, the image, then the answer cards;
  - before answering: a **Hint** button that expands `HintPanel` and calls `useHint`;
  - tapping an answer: calls `answer`, gives a haptic tick if haptics are on, marks the card correct or wrong, reveals the correct answer, and shows `ExplanationPanel` (Markdown explanation and reference);
  - Previous and Next buttons, and swiping left or right;
  - a bookmark star in the app bar;
  - an overflow menu item "Report a problem". It opens a dialog with a text field, then `Share.share('Lectrical Learn report\nBank: <title> (<bankId>)\nQuestion: <id>\n<question>\n\n<note>')` and `addReport`;
  - Finish on the last question.
- **Paused screen:** shows "Paused", the time used, **Resume** and **Leave and resume later**, which goes back to home. Pause and resume call the repository.
- **Results:**
  - the score as "x / n (p%)" in large text;
  - Pass or Fail chips for mock tests;
  - section bars;
  - the time taken;
  - "Hints used: k" for practice;
  - buttons: Review all, Review wrong, and Practise my mistakes. Practise my mistakes starts a practice session from the wrong items' question IDs that still exist in the bank.
- **Review:** each item drawn from its snapshot, showing your answer and the correct answer with `AnswerCard` states, plus the explanation.

- [ ] **Step 1: Write failing widget tests,** with an in-memory `ProgressDb`, a fixture bank and an override for `banksProvider`:
  - `hint shown in practice and recorded`;
  - `answering shows Correct label and explanation`;
  - `wrong answer shows Your answer and reveals correct`;
  - `start disabled when nothing matches` (with the filter "Bookmarked" and no bookmarks, `find.text('No questions match these choices')` is shown and Start's `onPressed` is null);
  - `pause then leave shows continue card on home`;
  - `results render from snapshot after bank change` (finish a session, then override `banksProvider` with the question's text changed; review still shows the old text);
  - `missing image shows placeholder`.
- [ ] **Step 2:** Run `flutter test test/modules/mcq/learn`. Expected: FAIL.
- [ ] **Step 3:** Implement the screens, widgets and routes.
- [ ] **Step 4:** Run `flutter test`. Expected: PASS. Then run `flutter run` on the phone. The owner does a practice session with the sample bank, uses a hint, pauses, closes the app, reopens it and resumes.
- [ ] **Step 5: Commit:** `feat: learner home, practice mode and results`.

### Task 9: Mock tests

**Files:**
- Create: `lib/modules/mcq/learn/mock_setup_screen.dart`, `widgets/question_grid.dart`, `test/modules/mcq/learn/mock_flow_test.dart`
- Modify: `session_screen.dart`, `mcq_module.dart` (routes)

**Interfaces:**
- Produces: the route `/mcq/bank/:bankId/mock` → `MockSetupScreen`.

**Behaviour:**
- **Mock setup:** a list of the bank's `tests.yaml` templates (title, number of questions, time and pass mark), each with a shortfall warning if needed. There's also a **Custom mock** card: sections, count, time limit (default 30 minutes) and pass mark (default 60%). Start calls `pickQuestions` with one `SectionRequest` per template section, then `start(mode: mock, limitSeconds, passMarkPercent)`.
- **Session screen (mock):**
  - no hint button and no right or wrong colours: a selected answer uses the `selected` state only;
  - a countdown timer that turns red under 5 minutes;
  - a flag toggle;
  - a grid button that opens `QuestionGrid`, a bottom sheet with numbered tiles marked answered (filled), unanswered (outlined) or flagged (with a flag icon); tapping a tile jumps to that question;
  - Previous and Next, which are always enabled;
  - **Submit** opens a dialog: "Submit test? n unanswered, m flagged."
  - When time runs out it finishes automatically and goes to the results with a "Time's up" banner.
- **Results:** shows Pass or Fail and the breakdown by section, using the section of each template entry.

- [ ] **Step 1: Write failing widget tests:**
  - `mock hides hints and feedback`: there's no Hint button, and after tapping an answer `find.text('Correct')` and `find.text('Your answer')` find nothing.
  - `grid jumps to question`.
  - `submit dialog counts unanswered and flagged`.
  - `time up auto-submits`, using a fake clock moved past the limit followed by a pump.
  - `pass mark inclusive on results`.
- [ ] **Step 2:** Run `flutter test test/modules/mcq/learn/mock_flow_test.dart`. Expected: FAIL.
- [ ] **Step 3:** Implement it.
- [ ] **Step 4:** Run `flutter test`. Expected: PASS. The owner sits `sample-mock` on the phone.
- [ ] **Step 5: Commit:** `feat: mock tests with grid navigation, flags and countdown`.

### Task 10: Progress screen, bookmarks, reports, progress backup

**Files:**
- Create: `lib/modules/mcq/learn/progress_screen.dart`, `reports_screen.dart`, `lib/modules/mcq/data/progress_backup.dart`, `test/modules/mcq/data/progress_backup_test.dart`
- Modify: `mcq_module.dart` (routes and `settingsSection`)

**Interfaces:**
- Produces:
  - Routes: `/mcq/progress` and `/mcq/reports`.
  - `ProgressBackup(ProgressDb db, DateTime Function() now)` with `Future<File> export()` and `Future<void> import(File zip)`.
    - `export()` writes `lectrical-progress-yyyyMMdd-HHmm.zip` containing `progress.json`: `{"schemaVersion": 1, "tables": {...all four tables...}}`.
    - `import()` throws `BackupFormatException` with one of these exact messages: `'This file is not a Lectrical Learn progress backup'`, `'This backup is from a newer version of the app'` or `'This backup is damaged'`. It replaces everything in one transaction, and only after the whole file has been checked.

**Behaviour:**
- **Progress screen:**
  - a selector for which bank to show;
  - a coverage ring and an accuracy figure;
  - the weakest 3 sections, each tapping through to practice for that section;
  - accuracy for every section;
  - an `fl_chart` line of mock scores over time, with a dashed line at the pass mark;
  - session history, where tapping an entry opens its results.
- **MCQ settings section:**
  - theme;
  - haptics;
  - which banks to show;
  - **Export progress**, which uses the share sheet;
  - **Import progress**, which uses `file_picker` and asks "This replaces all your scores and history on this device. Continue?";
  - a link to the reports list.

- [ ] **Step 1: Write failing tests:**
  - `export then import round-trips all tables`;
  - one test for each rejection, checking its message and that the row counts are unchanged.
- [ ] **Step 2:** Run the tests. Expected: FAIL.
- [ ] **Step 3:** Implement it.
- [ ] **Step 4:** Run `flutter test`. Expected: PASS.
- [ ] **Step 5: Commit:** `feat: progress screen, reports list and progress backup`.

### Task 11: Phone bank updates from GitHub

**Files:**
- Create: `lib/modules/mcq/data/bank_updater.dart`, `lib/modules/mcq/learn/bank_source_settings.dart`, `test/modules/mcq/data/bank_updater_test.dart`

**Interfaces:**
- Consumes: `BankStore`, `SettingsRepository`, `loadBanksRepo`, `bankContentHash`, `MemorySource`.
- Produces:
  - `class UpdateResult { final UpdateStatus status /* upToDate, updated, offline, failed */; final List<String> messages; }`
  - `BankUpdater(http.Client client, BankStore store, SettingsRepository settings, DateTime Function() now)` with:
    - `Future<UpdateResult> update()`
    - `Future<UpdateResult?> autoUpdateIfDue()`, which runs only if `lastUpdateCheck` is more than 24 hours old.
  - **Algorithm:**
    1. `GET https://api.github.com/repos/<repo>/commits/<branch>` with the headers `Accept: application/vnd.github+json` and, if there's a phone token, `Authorization: Bearer <token>`. Read `sha` from the response.
    2. If the SHA equals `installedSha`, return `upToDate` ("Up to date").
    3. Otherwise `GET https://codeload.github.com/<repo>/zip/<sha>` (with the same auth header). Strip the zip's top folder, then call `loadBanksRepo(MemorySource)`.
    4. For each valid bank whose content hash differs from the installed one, call `replaceBank`, and add the message `"<title> updated"`, with `": N new questions"` when the count went up.
    5. For each invalid bank, keep the installed copy and add the message `"<title> has errors in the online copy — kept your current version"`.
    6. Save the hashes, `installedSha` and `lastUpdateCheck`.
    7. A network error gives `offline`, with the message "Couldn't reach GitHub. Your banks still work offline."
    8. A 404 gives `failed`, with the message "Repo or branch not found: <repo>@<branch>".
  - The settings section shows the repo (`owner/name`), the branch, an optional token field (obscured; saved to secure storage), **Update banks** with a spinner and the result messages, and the time of the last update.
  - Call `autoUpdateIfDue()` once after the first frame. It is silent apart from showing a snackbar when banks were updated.

- [ ] **Step 1: Write failing tests,** using `MockClient` from `package:http/testing.dart`:
  - `same sha downloads nothing` (asserts that no codeload request is made);
  - `updates changed bank and reports new questions`;
  - `invalid bank keeps old copy while others update`;
  - `push made outside the app is picked up` (a new SHA with valid content gives `updated`);
  - `offline returns offline status`;
  - `404 reports repo not found`;
  - `token sent as bearer only when set`.
- [ ] **Step 2:** Run the tests. Expected: FAIL.
- [ ] **Step 3:** Implement the updater and its settings UI. After a successful update, call `ref.invalidate(banksProvider)`.
- [ ] **Step 4:** Run `flutter test`. Expected: PASS. Then, on the phone, the owner runs **Update banks** against the real `lectrical/question-banks` and sees "Up to date" or the sample bank being updated.
- [ ] **Step 5: Commit:** `feat: phone bank updates from GitHub by commit SHA`.

### Task 12: Author data operations (Windows)

**Files:**
- Create: `lib/modules/mcq/author/bank_editor.dart`, `csv_import.dart`, `image_import.dart`; `test/modules/mcq/author/bank_editor_test.dart`, `csv_import_test.dart`, `image_import_test.dart`

**Interfaces:**
- Consumes: `bank_format` (the parser, writer, `newQuestionId`, `slugify` and validator).
- Produces:
  - `class SectionNotEmptyException implements Exception {}`
  - `BankEditor(String repoPath)`. Every method reads the current files from disk, changes them, writes them back with the `bank_format` writers, and returns the reloaded `LoadResult`.
    - `Future<LoadResult> createBank(String title)` creates `banks/<slug>/bank.yaml`, an empty `tests.yaml`, and the `sections/` and `images/` folders.
    - `Future<LoadResult> saveMeta(String folder, BankMeta meta)`. The `id` can't be changed.
    - `Future<LoadResult> addSection(String folder, String title, {String? parentId})` creates `sections/<id>.yaml` with `questions: []`.
    - `renameSection(folder, sectionId, title)`. The ID and file stay the same.
    - `moveSection(folder, sectionId, {String? newParentId, required int index})` throws `ArgumentError` when moving a section into its own descendant.
    - `deleteSection(folder, sectionId)` throws `SectionNotEmptyException` if the section or anything below it has questions. Otherwise it removes the entry and its file.
    - `Future<LoadResult> saveQuestion(String folder, Question q)`. A question with an empty `id` gets `newQuestionId()`. A question whose `sectionId` changed is moved to the other file. A new question is added at the end of its section.
    - `deleteQuestions(folder, Set<String> ids)`, `moveQuestions(folder, Set<String> ids, String toSectionId)`, `tagQuestions(folder, Set<String> ids, String tag)`
    - `reorderQuestion(folder, sectionId, String id, int newIndex)`
    - `saveTests(folder, List<TestTemplate> tests)`
  - `class CsvImportResult { final int added; final List<String> errors /* "Row N: message" */; }`
  - `Future<CsvImportResult> importCsv(BankEditor editor, String folder, String csvText)`.
    - The header must be exactly `section,question,a,b,c,d,e,f,correct,hint,explanation,reference,tags,image`.
    - `section` can be a section ID or a section title. An unknown section gives `Row N: unknown section "<x>"`.
    - `correct` is a letter from `a` to `f` that points at a filled-in answer.
    - Rows with errors are skipped, and the valid rows are imported.
  - `Future<String> importImage(String bankFolderPath, String sourcePath)`. Copies the image to `images/<slug-of-name>.<ext>`, making the name unique if needed. If the file is over 1 MB, or its long side is over 1600 px, it re-encodes the image as JPG at quality 85 with the long side at most 1600 px. Returns the relative path `images/…`. Unsupported types throw `FormatException('Image must be PNG, JPG or WebP')`.

- [ ] **Step 1: Write failing tests** against a temp copy of the fixture repo:
  - `saveQuestion new gets id and appends`, and `saveQuestion moves between sections`;
  - `deleteSection non-empty throws`, and `moveSection into descendant throws`;
  - `edited files stay valid and stable` (after each operation `validateBank` reports no issues, and saving twice changes nothing);
  - `csv imports valid rows and reports bad ones` (one good row, and one with `correct=e` where `e` is blank, which gives `Row 3: correct answer "e" is blank`);
  - `large image is resized under 1 MB`.
- [ ] **Step 2:** Run the tests. Expected: FAIL.
- [ ] **Step 3:** Implement it.
- [ ] **Step 4:** Run `flutter test`. Expected: PASS.
- [ ] **Step 5: Commit:** `feat: author file operations, CSV and image import`.

### Task 13: Author UI (Windows)

**Files:**
- Create, under `lib/modules/mcq/author/`: `author_shell.dart` (three-pane), `bank_tree.dart`, `question_list.dart`, `question_editor.dart`, `phone_preview.dart`, `tests_editor.dart`, `bank_settings_screen.dart`, `author_controller.dart`; and `test/modules/mcq/author/question_editor_test.dart`
- Modify: `mcq_module.dart`. On Windows it adds the route `/mcq/author` and an "Author" action to the home tile.

**Interfaces:**
- Consumes: `BankEditor`, `importCsv`, `importImage`, `loadBanksRepo(DirectorySource)`, `validateBank`, and the learner `AnswerCard` and `QuestionImage` for the preview.
- Produces:
  - `AuthorController` (a Riverpod `Notifier`), holding `List<LoadResult> banks`, `String? selectedFolder`, `String? selectedSectionId`, `String? selectedQuestionId`, `String search` and `Set<AuthorFilter> filters` (`hasErrors`, `noExplanation`, `noHint`).
  - It watches `localBanksPath` with `Directory.watch(recursive: true)`, debounced to 300 ms, then reloads and refreshes. If the folder is missing, it shows "Set up publishing first", which links to the publishing settings from Task 14.

**Behaviour:**
- **Left pane:** banks with their sections in a tree, with a red dot on any bank that has issues.
  - Drag to reorder or move sections.
  - The context menu offers Add subsection, Rename and Delete. If Delete hits `SectionNotEmptyException`, a dialog says "This section still has questions" and offers "Move them to…", which opens a section picker.
  - "New bank" and "Import CSV" buttons sit at the bottom.
- **Middle pane:** the question list for the selected section, or for the whole bank while searching. Each row shows the first line, an ID chip and warning icons (no explanation, no hint, has errors).
  - The search box matches text, tag or exact ID.
  - Filter chips, and multi-select (Ctrl or Shift-click) with Move, Tag and Delete actions.
- **Right pane:** the editor.
  - Fields: question (multi-line), answers (a radio button for the correct one, add and remove within 2 to 6, drag to reorder), keep order, hint, explanation (Markdown with an Edit/Preview toggle), reference, difficulty (none or 1 to 3), tags (chips) and image.
  - Images can be dragged in with `desktop_drop`, pasted from the clipboard, picked with a button, or removed.
  - Issues from `validateBank` for this question show above the fields as you type.
  - **Autosave:** 800 ms after the last change, if the question is valid. An invalid question shows "Not saved — fix the errors above".
  - The question's ID shows read-only, with a copy button.
  - **`PhonePreview`:** a 390 × 780 frame showing how the question looks in practice mode, using the learner widgets, with toggles for Before, Correct and Wrong.
- **Shortcuts:** `Ctrl+N` adds a new question in the current section. `Ctrl+S` saves now. `Ctrl+Enter` saves and starts a new question in the same section. `Ctrl+F` focuses search.
- **Tests editor (a tab for each bank):** the list of templates, with title, time, pass mark and sections (a section picker plus a count). Each section shows "N available" and warns when the count is higher.
- **Bank settings:** title, description, colour (preset swatches plus a hex field), icon (a picker with about 30 Material icon names) and licence.

- [ ] **Step 1: Write failing widget tests** with a temp fixture repo:
  - `ctrl+enter saves and opens a blank question in same section`;
  - `invalid question is not saved and shows message`;
  - `external file change reloads list` (write a section file directly, wait 400 ms, and the new question shows);
  - `delete non-empty section offers move`.
- [ ] **Step 2:** Run the tests. Expected: FAIL.
- [ ] **Step 3:** Implement it.
- [ ] **Step 4:** Run `flutter test`. Expected: PASS. Then run `flutter run -d windows`: the owner adds a section and 3 questions, one with a dragged-in image, and edits `tests.yaml` in the app. Then Claude edits a section file directly, and the owner sees the change appear in the app.
- [ ] **Step 5: Commit:** `feat: Windows author area with live reload and phone preview`.

### Task 14: Publishing (Windows)

**Files:**
- Create: `lib/modules/mcq/author/git_publisher.dart`, `publish_panel.dart`, `publishing_settings.dart`, and `test/modules/mcq/author/git_publisher_test.dart`

**Interfaces:**
- Produces:
  - `class GitResult { final int exitCode; final String stdout, stderr; }`
  - `class GitRunner { GitRunner({String executable = 'git'}); Future<GitResult> run(List<String> args, {required String workingDir, String? token}); }`
    - Every call passes `-c credential.helper=` and sets the environment variable `GIT_TERMINAL_PROMPT=0`.
    - When `token` is set, it writes a one-off `askpass.cmd` to a temp directory, sets `GIT_ASKPASS` to it and puts the token in `LECTRICAL_GIT_TOKEN` for that process only. It deletes the script afterwards.
      - The script prints `x-access-token` when the prompt contains "Username", and `%LECTRICAL_GIT_TOKEN%` otherwise.
    - `stdout` and `stderr` are cleaned with `redact(token)` before they are returned or logged.
  - `class ChangedFile { final String path; final String bankFolder; final String status; }`
  - `enum PublishStatus { published, nothingToPublish, blockedByErrors, conflict, authFailed, failed }`
  - `class PublishOutcome { final PublishStatus status; final String message; }`
  - `GitPublisher(GitRunner git, SettingsRepository settings, Future<List<LoadResult>> Function() validate)` with:
    - `Future<PublishOutcome> clone()`
    - `Future<String> testConnection()`. Runs `ls-remote`, then `push --dry-run`. Returns a readable report: "Can read ✓ / Can push ✓", or the failure.
    - `Future<List<ChangedFile>> changes()`, from `status --porcelain`
    - `Future<String> defaultMessage()`, which gives "Update <bank titles, comma-separated>"
    - `Future<PublishOutcome> publish(String message)`
      1. Validate. If there are any issues, return `blockedByErrors`.
      2. If there are no changes, return `nothingToPublish` ("Nothing to publish").
      3. `add -A`.
      4. `-c user.name=<n> -c user.email=<e> commit -m <message>`.
      5. `pull --rebase`. On a conflict, run `rebase --abort` and return `conflict` with the exact message "The online copy changed in a way that clashes with yours. Open the folder in VS Code to fix it." Your commit is kept locally.
      6. `push`.
      - An authentication failure (stderr matches `Authentication failed|403|could not read Username`) gives `authFailed` with the message "GitHub rejected the token. Check it in Publishing settings."
    - `Future<PublishOutcome> getLatest()` runs `pull --rebase`, or aborts and reports `conflict` the same way.
  - **Publishing settings screen:** repo URL, branch, local folder (a folder picker), author name and email, a token field (obscured; saved to secure storage; "Clear" removes it), plus the **Clone**, **Test connection** and **Open folder in VS Code** (`code <path>`) buttons.
  - **Publish panel:** changed files grouped by bank; the validation issues, which stop Publish; the commit message field, filled with `defaultMessage()`; and the **Publish** and **Get latest** buttons. It shows the outcome, and "Last published: <time>" after a success.

- [ ] **Step 1: Write failing tests,** using a temporary bare repo (`git init --bare`) as the remote and two clones, "app" and "other":
  - `publish commits with configured author and pushes`;
  - `publish blocked by validation errors`;
  - `nothing to publish`;
  - `publish rebases onto remote change` (other pushes a change to file A, and the app publishes a change to file B);
  - `conflict leaves remote untouched` (both change the same line; the result is `conflict`, the remote's head is unchanged, and the local working tree is clean);
  - `token never written to git config` (publish with `token: 'ghp_TESTTOKEN'`; neither `.git/config` nor `GitResult.stdout/stderr` contains `ghp_TESTTOKEN`);
  - `redact masks token in output`.
- [ ] **Step 2:** Run the tests. Expected: FAIL.
- [ ] **Step 3:** Implement it.
- [ ] **Step 4:** Run `flutter test`. Expected: PASS.
- [ ] **Step 5: Manual end-to-end with the owner.**
  1. The owner creates a fine-grained token, with "Contents: read and write" on `lectrical/question-banks` only, and enters it.
  2. **Test connection.** Expected: both ticks.
  3. Edit a question and **Publish** ("Update Electrical sample bank").
  4. On the phone, **Update banks**. Expected: "Electrical sample bank updated".
- [ ] **Step 6: Commit:** `feat: publish banks to GitHub from Windows`.

### Task 15: Release build, docs and final checks

**Files:**
- Create: `README.md`
- Modify: `AGENTS.md` (final architecture notes)

- [ ] **Step 1:** Run `flutter analyze`. Expected: no issues. Run `flutter test` and `dart test` in `packages/bank_format`. Expected: all pass.
- [ ] **Step 2:** Run `flutter build apk --release`, then `flutter install --release` with the phone connected. Expected: it installs over the debug build without asking to uninstall, and the progress from development is still there.
- [ ] **Step 3:** Run `flutter build windows --release`. Expected: `build\windows\x64\runner\Release\lectrical_learn.exe` runs and opens the Author area.
- [ ] **Step 4:** Write `README.md`. Cover:
  - what the app is;
  - the setup steps from Task 1;
  - running, testing, building, and `build_runner`;
  - the banks repo and publishing flow;
  - the keystore and why to back it up;
  - how to add a module;
  - notes for later: iOS needs a macOS build (Codemagic or GitHub Actions) and an Apple Developer account.
- [ ] **Step 5: Commit:** `docs: README and release build checks`. Then ask the owner whether to push `feature/lectrical-learn-v1` and open a pull request.
