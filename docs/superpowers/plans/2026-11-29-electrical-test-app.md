> **Superseded** by `docs/superpowers/specs/2026-11-29-lectrical-learn-design.md` and `docs/superpowers/plans/2026-11-29-lectrical-learn-v1.md`. Kept for history only.

# Lectrical Learn Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build an offline Flutter app for Android (main use) and Windows (dev testing). The owner uses it to write multiple-choice questions on electrical topics, sort them into categories, sit mock tests and full tests, and track scores.

**Architecture:** The app is a single Flutter project at the repo root, laid out by feature under `lib/`. Each feature folder holds its repository, pure logic and screens. One Drift (SQLite) database stores everything on the device. The logic that draws questions, scores tests and runs the timer is written as plain Dart functions with unit tests, so the screens stay thin. Riverpod providers wire the repositories into the screens.

**Tech Stack:** Flutter (stable), Dart, drift + drift_flutter + drift_dev/build_runner, flutter_riverpod (plain providers, no riverpod_generator), go_router, image_picker, file_picker, share_plus, archive, path_provider, shared_preferences, fl_chart, uuid.

**Spec:** `docs/superpowers/specs/2026-11-28-electrical-test-app-design.md`

## Global Constraints

- Works fully offline. No network calls anywhere in the app.
- Every table row has a `TEXT` UUID primary key (`id`), plus `createdAt`, `updatedAt` and a nullable `deletedAt`. Deletes are soft deletes, and every normal query filters on `deletedAt IS NULL`.
- Each question has 2 to 6 answer options, 4 by default, with exactly one correct.
- Option order is shuffled when a test is taken, unless the question's `keepOptionOrder` is set.
- Unanswered questions count as wrong.
- Every Android build, debug and release, is signed with the same upload key, so an update never forces an uninstall that wipes data.
- The Android package id is `com.lectrical.learn`, the Dart package name is `lectrical_learn`, and the display name is "Lectrical Learn".
- Keep the code plain and readable, because the owner will maintain it. No code generation except Drift's.
- Drift reserves `text()` for declaring columns, so question and option text columns are named `body`.
- Run commands from the repo root `C:\git\lectrical\learn` in PowerShell.

## Review Focus

1. **A full test's time runs out while the app is closed.** When the app is reopened, the attempt is finished automatically and scored. The answers already given count, and the rest count as wrong (Task 7 test `expired attempt auto-finishes on resume`).
2. **A category or section has fewer questions than asked for.** The test starts with what is available and shows a warning. If no questions are available, the start button is disabled with the message "No questions in the chosen categories" (Task 6 shortfall tests; Task 8 widget test).
3. **A question is edited or deleted after it was used in a test.** The results and review screens for past attempts show the question as it was when it was answered (Task 7 test `snapshot survives question edit and delete`).
4. **A backup file is corrupt, not a backup, or from a newer schema.** The import is refused with a message, and nothing on the device changes (Task 11 tests).
5. **A question's image file is missing from storage.** The question still shows, with a "missing image" placeholder in place of the image, and nothing crashes (Task 5 widget test `missing image shows placeholder`).

---

## File Structure

```
lib/
  main.dart                      app entry; ProviderScope; opens DB
  app.dart                       MaterialApp.router, light/dark themes
  router.dart                    go_router routes for every screen
  common/ids.dart                newId()
  common/clock.dart              clockProvider
  db/tables.dart                 Drift table classes
  db/database.dart               AppDatabase, schemaVersion, migrations, databaseProvider
  categories/category_tree.dart  pure tree building / descendants
  categories/category_repository.dart
  questions/question_validation.dart
  questions/question_repository.dart
  questions/image_store.dart
  questions/question_bank_screen.dart
  questions/category_questions_screen.dart
  questions/question_editor_screen.dart
  questions/question_image.dart  image widget with missing-file placeholder
  exams/question_snapshot.dart
  exams/question_draw.dart       pure drawing + option ordering
  exams/scoring.dart             pure scoring
  exams/timer.dart               pure remaining-time logic
  exams/attempt_repository.dart
  exams/template_repository.dart
  exams/mock_setup_screen.dart
  exams/templates_screen.dart
  exams/template_editor_screen.dart
  exams/runner_screen.dart
  exams/results_screen.dart
  progress/stats_repository.dart
  progress/progress_screen.dart
  home/home_screen.dart
  settings/settings_repository.dart
  settings/backup_service.dart
  settings/settings_screen.dart
test/  (mirrors lib/)
  helpers/test_db.dart           AppDatabase(NativeDatabase.memory()) + seed helpers
```

---

### Task 1: Toolchain, project scaffold and signing

The owner has to click through some of these steps. Ask them, and wait, at each installer.

**Files:**
- Create: Flutter project at the repo root (`flutter create`), `lib/main.dart`, `lib/app.dart`, `lib/router.dart`, `lib/home/home_screen.dart` (placeholder), `test/app_smoke_test.dart`, `.gitignore` additions, `android/app/build.gradle.kts` signing config, `android/key.properties` (gitignored)

**Interfaces:**
- Produces: `LectricalApp` widget in `lib/app.dart`; `appRouter` (`GoRouter`) in `lib/router.dart` with route `/` → `HomeScreen`.

- [ ] **Step 1: Install tools (owner).** Flutter SDK (stable) to `C:\dev\flutter`, with `C:\dev\flutter\bin` added to the user PATH. Then VS Code with the Flutter and Dart extensions, and Android Studio. In Android Studio's SDK Manager, add the Android SDK command-line tools. In the Visual Studio Installer, add the "Desktop development with C++" workload to Visual Studio 2022.
- [ ] **Step 2: Accept the Android licences and check the setup.** Run `flutter doctor --android-licenses`. The owner answers the prompts in a terminal tab. Then run `flutter doctor`. Expected: ✓ next to Flutter, Android toolchain, Visual Studio and Windows. A Chrome warning can be ignored.
- [ ] **Step 3: Connect the phone (owner).** Turn on Developer options and USB debugging, plug the phone in, and accept the prompt. Run `flutter devices`. Expected: the phone and `Windows (desktop)` are both listed.
- [ ] **Step 4: Create the project.** Run `flutter create --org com.lectrical --project-name lectrical_learn --platforms android,windows .` Set the Android label and the Windows window title to "Lectrical Learn". Add all the packages in the Tech Stack with `flutter pub add`, and add `drift_dev` and `build_runner` with `flutter pub add --dev`.
- [ ] **Step 5: Create the upload key.** Run `keytool -genkey -v -keystore $env:USERPROFILE\.lectrical\upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload`. The owner chooses the password and types it in. Write `android/key.properties` containing `storeFile`, `storePassword`, `keyAlias` and `keyPassword`, and add it to `.gitignore`. In `android/app/build.gradle.kts`, load `key.properties`, define `signingConfigs.create("upload")`, and set both `buildTypes.debug` and `buildTypes.release` to use it. Tell the owner to back up the `.jks` file and its password somewhere safe. Without it, updating the app later means uninstalling it first, which loses the data.
- [ ] **Step 6: Write the smoke test.** It checks that the app shows the home screen.

```dart
testWidgets('app starts on home screen', (tester) async {
  await tester.pumpWidget(const ProviderScope(child: LectricalApp()));
  await tester.pumpAndSettle();
  expect(find.text('Lectrical Learn'), findsOneWidget); // AppBar title
});
```

- [ ] **Step 7: Implement `LectricalApp`, `appRouter` and a placeholder `HomeScreen`** with an AppBar titled "Lectrical Learn". Use Material 3 with a seed colour of `Colors.amber`, a light and a dark theme, and `themeMode: ThemeMode.system` for now.
- [ ] **Step 8: Verify.** Run `flutter test`. Expected: PASS. Then run `flutter run -d windows`, and `flutter run` with the phone connected. Expected: the home screen shows on both.
- [ ] **Step 9: Commit.** Run `git checkout -b feature/app-foundation`, then `git add -A` and commit with the message `chore: scaffold Flutter app with shared signing key`. Check that `key.properties` is not staged.

### Task 2: Database schema

**Files:**
- Create: `lib/common/ids.dart`, `lib/common/clock.dart`, `lib/db/tables.dart`, `lib/db/database.dart`, `test/helpers/test_db.dart`, `test/db/database_test.dart`

**Interfaces:**
- Produces:
  - `String newId()`, which returns a UUID v4.
  - `final clockProvider = Provider<DateTime Function()>((_) => DateTime.now);`
  - `AppDatabase(QueryExecutor e)`, with `schemaVersion == 1`.
  - `final databaseProvider = Provider<AppDatabase>` opens `driftDatabase(name: 'lectrical_learn')` and closes it on dispose.
  - The tables are below. Each has `id` (TEXT PK), `createdAt`, `updatedAt` and `deletedAt` (nullable `DateTime`).
    - `Categories`: `name`, `parentId` (nullable), `sortOrder` (int).
    - `Questions`: `categoryId`, `body`, `imagePath?` (a file name only), `explanation?`, `reference?`, `keepOptionOrder` (bool, default false).
    - `AnswerOptions`: `questionId`, `body`, `isCorrect`, `sortOrder`.
    - `TestTemplates`: `name`, `timeLimitMinutes`, `passMarkPercent`.
    - `TemplateSections`: `templateId`, `categoryId`, `questionCount`, `sortOrder`.
    - `Attempts`: `type` (text: `'mock'` or `'full'`), `templateId?`, `startedAt`, `finishedAt?`, `timeLimitMinutes?`, `passMarkPercent?`, `scorePercent?` (real), `passed?`, `instantFeedback` (bool).
    - `AttemptAnswers`: `attemptId`, `questionId`, `position` (int), `sectionCategoryId?`, `chosenOptionId?`, `isCorrect?`, `flagged` (bool), `timeTakenSeconds` (int, default 0), `snapshotJson` (text).
  - `test/helpers/test_db.dart` provides `AppDatabase openTestDb()`, which uses `NativeDatabase.memory()`.

- [ ] **Step 1: Write a failing round-trip test** for each table, covering insert, read and soft delete.

```dart
test('soft-deleted category is excluded by live query', () async {
  final db = openTestDb();
  final id = newId();
  await db.into(db.categories).insert(CategoriesCompanion.insert(
      id: id, name: 'BS 7671', sortOrder: 0, createdAt: t0, updatedAt: t0));
  await (db.update(db.categories)..where((c) => c.id.equals(id)))
      .write(CategoriesCompanion(deletedAt: Value(t0)));
  final live = await (db.select(db.categories)..where((c) => c.deletedAt.isNull())).get();
  expect(live, isEmpty);
});
```

- [ ] **Step 2: Run** `flutter test test/db`. Expected: FAIL, because the tables are not defined yet.
- [ ] **Step 3: Implement the tables and `AppDatabase`, then generate the code** with `dart run build_runner build --delete-conflicting-outputs`. If `flutter test` can't load SQLite on Windows, follow the "Testing" page of the drift documentation for the version in `pubspec.lock`.
- [ ] **Step 4: Run** `flutter test test/db`. Expected: PASS.
- [ ] **Step 5: Commit** with the message `feat: add Drift schema v1`.

### Task 3: Categories

**Files:**
- Create: `lib/categories/category_tree.dart`, `lib/categories/category_repository.dart`, `test/categories/category_tree_test.dart`, `test/categories/category_repository_test.dart`

**Interfaces:**
- Produces:
  - `class CategoryNode { final Category category; final List<CategoryNode> children; final int questionCount; /* includes descendants */ }`
  - `List<CategoryNode> buildTree(List<Category> live, Map<String, int> directQuestionCounts)`. The root nodes are sorted by `sortOrder`, then by `name`. A category whose parent is missing is treated as a root.
  - `Set<String> descendantsOf(String id, List<Category> live)`. The result includes `id` itself.
  - `class CategoryNotEmptyException implements Exception`
  - `CategoryRepository(AppDatabase db, DateTime Function() now)` with:
    - `Future<String> create(String name, {String? parentId})`
    - `Future<void> rename(String id, String name)`
    - `Future<void> move(String id, String? newParentId)`. Throws `ArgumentError` if the new parent is the category itself or one of its descendants.
    - `Future<void> delete(String id)`. Throws `CategoryNotEmptyException` if the category has live questions or live child categories.
    - `Stream<List<CategoryNode>> watchTree()`. Counts each category's live questions directly from the `questions` table, so it doesn't depend on Task 4.
    - `Future<Set<String>> descendantIds(String id)`
    - `Future<List<Category>> all()`
  - `final categoryRepositoryProvider = Provider<CategoryRepository>`

- [ ] **Step 1: Write failing tests.** Cover: `buildTree` nests children and adds up question counts from the descendants; `descendantsOf` works three levels deep; `move` into its own descendant throws `ArgumentError`; `delete` with a live question throws `CategoryNotEmptyException`; `delete` of an empty category sets `deletedAt` and hides it from `watchTree`.

```dart
test('questionCount includes descendants', () {
  final tree = buildTree([cat('a'), cat('b', parent: 'a')], {'a': 2, 'b': 3});
  expect(tree.single.questionCount, 5);
  expect(tree.single.children.single.questionCount, 3);
});
```

- [ ] **Step 2: Run** `flutter test test/categories`. Expected: FAIL.
- [ ] **Step 3: Implement** `category_tree.dart` and `CategoryRepository`. Every write sets `updatedAt` to `now()`.
- [ ] **Step 4: Run** `flutter test test/categories`. Expected: PASS.
- [ ] **Step 5: Commit** with the message `feat: categories with nesting and safe delete`.

### Task 4: Questions and images (data)

**Files:**
- Create: `lib/questions/question_validation.dart`, `lib/questions/question_repository.dart`, `lib/questions/image_store.dart`, `test/questions/question_validation_test.dart`, `test/questions/question_repository_test.dart`

**Interfaces:**
- Consumes: `AppDatabase`, `newId()`.
- Produces:
  - `class OptionDraft { String body; bool isCorrect; }`
  - `class QuestionDraft { String? id; String categoryId; String body; String? imagePath; String? explanation; String? reference; bool keepOptionOrder; List<OptionDraft> options; }`. `QuestionDraft.blank(categoryId)` starts with 4 empty options.
  - `List<String> validateDraft(QuestionDraft d)` returns these exact messages, in this order: `'Enter the question text'`, `'Add at least 2 answers'`, `'No more than 6 answers'`, `'Every answer needs text'`, `'Mark exactly one answer as correct'`. Text is trimmed before it is checked.
  - `class ValidationException implements Exception { final List<String> errors; }`
  - `class QuestionWithOptions { final Question question; final List<AnswerOption> options; }`
  - `QuestionRepository(AppDatabase db, DateTime Function() now)` with:
    - `Future<String> save(QuestionDraft d)`. Validates the draft first. Inserts a new question, or updates an existing one, in a single transaction. The old options are soft-deleted and the draft's options are inserted with `sortOrder` set to their index. Throws `ValidationException`.
    - `Future<void> delete(String id)` (soft delete)
    - `Future<void> moveTo(String id, String categoryId)`
    - `Future<QuestionWithOptions?> load(String id)`
    - `Future<List<QuestionWithOptions>> loadMany(Iterable<String> ids)`
    - `Stream<List<Question>> watchInCategory(String categoryId)`
    - `Future<List<Question>> search(String term)`. A case-insensitive `LIKE` on `body`, live rows only, at most 100 results.
    - `Future<List<String>> idsInCategories(Set<String> categoryIds)`
  - `ImageStore`:
    - `Future<Directory> dir()` returns `<app documents>/images`, creating it if needed.
    - `Future<String> importFile(String sourcePath)` copies the file in as `<uuid><ext>` and returns that file name.
    - `Future<File> fileFor(String fileName)`
    - `Future<void> remove(String fileName)`
  - `final questionRepositoryProvider`, `final imageStoreProvider`

- [ ] **Step 1: Write failing tests.** Validation: one test for each message, plus one where a valid 4-option draft gives `[]`. Repository tests:
  - `save` then `load` round-trips the question.
  - Editing with 3 options leaves exactly 3 live options.
  - `save` of an invalid draft throws and writes nothing.
  - `search('loop')` matches "Earth fault LOOP impedance".
  - A deleted question disappears from `watchInCategory` and from `search`.
- [ ] **Step 2: Run** `flutter test test/questions`. Expected: FAIL.
- [ ] **Step 3: Implement** the validation, the repository and `ImageStore` (using `path_provider`). Deleting a question leaves its image file in place, because past attempts and backups may still refer to it.
- [ ] **Step 4: Run** `flutter test`. Expected: PASS.
- [ ] **Step 5: Commit** with the message `feat: question storage, validation and image store`.

### Task 5: Question bank screens

**Files:**
- Create: `lib/questions/question_bank_screen.dart`, `lib/questions/category_questions_screen.dart`, `lib/questions/question_editor_screen.dart`, `lib/questions/question_image.dart`, `test/questions/question_editor_screen_test.dart`, `test/questions/question_image_test.dart`
- Modify: `lib/router.dart`, `lib/home/home_screen.dart` (add a "Question bank" button)

**Interfaces:**
- Consumes: `CategoryRepository`, `QuestionRepository`, `ImageStore`, `validateDraft`.
- Produces:
  - Routes:
    - `/bank` → `QuestionBankScreen`
    - `/bank/category/:id` → `CategoryQuestionsScreen`
    - `/bank/question/new?category=<id>` and `/bank/question/:id` → `QuestionEditorScreen`
  - `QuestionImage({required String? fileName})` shows the image, a `Key('image-missing')` placeholder ("Image missing") if the file doesn't exist, or nothing if `fileName` is null.

**Behaviour:**
- **Bank screen:** a tree of categories, expandable, with the question count shown. Tapping a category opens it. A menu on each category offers Rename, Add subcategory, Move and Delete. If Delete hits `CategoryNotEmptyException`, show the snackbar "Move or delete its questions and subcategories first". There's a FAB to add a top-level category, and a search field in the AppBar that lists matching questions.
- **Category screen:** lists the questions, showing the first line of each body, with a FAB to add a question. Each question has a menu with Move to… and Delete; Delete asks "Delete this question?" before going ahead.
- **Editor:** fields for the question text and an image. The image can be picked from the gallery, or taken with the camera (Android only; the camera button is hidden on Windows), and removed. Then the answer list: one field per answer with a radio button for the correct one, "Add answer" (hidden at 6) and remove (hidden at 2). Then explanation, reference, a "Keep answer order" switch and a category dropdown. Below are **Save** and **Save and add another**. Save and add another keeps the category, clears the form and focuses the question field.
- **Errors:** errors from `validateDraft` show above the buttons, and nothing is saved while there are any.

- [ ] **Step 1: Write failing widget tests**, using an in-memory database through `ProviderScope(overrides: [databaseProvider.overrideWithValue(openTestDb())])`:
  - `save with no correct answer shows error`: expects `find.text('Mark exactly one answer as correct')`, with no question in the database.
  - `save and add another keeps category and clears form`: after saving there is 1 question in the database, the question field is empty, and the category dropdown still shows the same category.
  - `missing image shows placeholder`: `QuestionImage(fileName: 'nope.jpg')` shows `Key('image-missing')`.
- [ ] **Step 2: Run** `flutter test test/questions`. Expected: FAIL.
- [ ] **Step 3: Implement** the three screens, `QuestionImage` and the routes.
- [ ] **Step 4: Run** `flutter test`. Expected: PASS. Then run `flutter run` on the phone. The owner adds a category, a subcategory and two questions, one with a photo, and confirms the counts update.
- [ ] **Step 5: Commit** with the message `feat: question bank screens and editor`.

### Task 6: Drawing questions, scoring and the timer (pure logic)

**Files:**
- Create: `lib/exams/question_snapshot.dart`, `lib/exams/question_draw.dart`, `lib/exams/scoring.dart`, `lib/exams/timer.dart`, and a matching `test/exams/*_test.dart` for each

**Interfaces:**
- Produces:
  - `class QuestionSnapshot { questionId, categoryId, body, imagePath?, explanation?, reference?, List<SnapshotOption> options /* in display order */, correctOptionId; toJson(); factory fromJson(Map); }` and `class SnapshotOption { id, body }`
  - `QuestionSnapshot snapshotOf(QuestionWithOptions q, Random random)`. Shuffles the options unless `keepOptionOrder` is set; otherwise sorts them by `sortOrder`.
  - `class SectionRequest { final String? sectionCategoryId; final List<String> candidateIds; final int count; }`
  - `class DrawnQuestion { final String questionId; final String? sectionCategoryId; }`
  - `class Shortfall { final String? sectionCategoryId; final int requested; final int available; }`
  - `class DrawResult { final List<DrawnQuestion> questions; final List<Shortfall> shortfalls; }`
  - `DrawResult drawQuestions(List<SectionRequest> sections, Random random)`. Sections are processed in order. Within each section the candidates are shuffled, and any question already drawn by an earlier section is skipped. Up to `count` are taken. Questions stay grouped by section, in section order.
  - `class SectionScore { final int correct; final int total; double get percent; }`
  - `class AttemptScore { final int correct; final int total; final double percent; final bool? passed; final Map<String?, SectionScore> bySection; }`
  - `AttemptScore scoreAnswers(List<({bool? isCorrect, String? sectionCategoryId})> answers, {int? passMarkPercent})`.
    - `isCorrect == null` (unanswered) counts as wrong.
    - `percent = total == 0 ? 0 : correct * 100 / total`, rounded to 1 decimal place.
    - `passed` is null when there's no pass mark; otherwise it is `percent >= passMarkPercent`.
  - `Duration? remainingTime({required DateTime startedAt, required int? timeLimitMinutes, required DateTime now})`. Returns null if there's no limit, and never goes below `Duration.zero`.
  - `bool isExpired(...)` takes the same arguments and is true when the remaining time is zero.

- [ ] **Step 1: Write failing tests.**

```dart
test('overlapping sections never repeat a question', () {
  final r = drawQuestions([
    SectionRequest(sectionCategoryId: 'parent', candidateIds: ['a', 'b', 'c'], count: 2),
    SectionRequest(sectionCategoryId: 'child', candidateIds: ['b', 'c'], count: 2),
  ], Random(1));
  expect(r.questions.map((q) => q.questionId).toSet().length, r.questions.length);
});
test('shortfall reported when not enough questions', () {
  final r = drawQuestions([SectionRequest(sectionCategoryId: 'x', candidateIds: ['a'], count: 5)], Random(1));
  expect(r.questions.length, 1);
  expect(r.shortfalls.single.requested, 5);
  expect(r.shortfalls.single.available, 1);
});
test('unanswered counts as wrong; pass mark inclusive', () {
  final s = scoreAnswers([(isCorrect: true, sectionCategoryId: 'a'), (isCorrect: null, sectionCategoryId: 'a')], passMarkPercent: 50);
  expect(s.correct, 1); expect(s.total, 2); expect(s.percent, 50.0); expect(s.passed, isTrue);
});
test('remaining time never negative', () {
  expect(remainingTime(startedAt: t0, timeLimitMinutes: 10, now: t0.add(const Duration(minutes: 30))), Duration.zero);
});
```

  Also cover: `keepOptionOrder` keeps the original order; the shuffle with `Random(1)` still contains every option; a `QuestionSnapshot` survives a `toJson`/`fromJson` round trip.
- [ ] **Step 2: Run** `flutter test test/exams`. Expected: FAIL.
- [ ] **Step 3: Implement** the four files.
- [ ] **Step 4: Run** `flutter test test/exams`. Expected: PASS.
- [ ] **Step 5: Commit** with the message `feat: question drawing, scoring and timer logic`.

### Task 7: Attempts (storage, resume, auto-finish)

**Files:**
- Create: `lib/exams/attempt_repository.dart`, `test/exams/attempt_repository_test.dart`

**Interfaces:**
- Consumes: `QuestionRepository.loadMany`, `snapshotOf`, `scoreAnswers`, `isExpired`, `DrawnQuestion`.
- Produces:
  - `enum AttemptType { mock, full }`, stored as `'mock'` / `'full'`.
  - `class AttemptView { final Attempt attempt; final List<AttemptAnswer> answers /* by position */; final List<QuestionSnapshot> snapshots /* same order */; }`
  - `AttemptRepository(AppDatabase db, QuestionRepository questions, DateTime Function() now, Random random)` with:
    - `Future<String> start({required AttemptType type, String? templateId, int? timeLimitMinutes, int? passMarkPercent, required bool instantFeedback, required List<DrawnQuestion> drawn})`
    - `Future<AttemptView> load(String attemptId)`
    - `Future<void> answer(String attemptAnswerId, String optionId, {required int timeTakenSeconds})`. Sets `chosenOptionId`, and sets `isCorrect` by comparing against the snapshot's `correctOptionId`. Changing an answer is allowed until the attempt is finished.
    - `Future<void> setFlag(String attemptAnswerId, bool flagged)`
    - `Future<AttemptScore> finish(String attemptId)`. Scores the attempt with `sectionCategoryId`, then writes `finishedAt`, `scorePercent` and `passed`. Calling it again on a finished attempt returns the stored score without changing anything.
    - `Future<Attempt?> findUnfinished()`. Returns the most recently started unfinished attempt. If it has expired, it calls `finish` and returns null.
    - `Future<List<String>> wrongLastTimeQuestionIds()`. Takes only finished attempts and, for each live question, looks at the latest answer by the attempt's `startedAt`. Includes the question if that answer's `isCorrect != true`.
    - `Stream<List<Attempt>> watchFinished()`. Newest first.
  - `final attemptRepositoryProvider`

- [ ] **Step 1: Write failing tests:**
  - `start stores snapshots in drawn order`.
  - `answer marks correctness from snapshot`.
  - `finish scores unanswered as wrong and sets passed`.
  - `snapshot survives question edit and delete`: start, edit the question's text, delete the question, then `load` still returns the original text and options.
  - `expired attempt auto-finishes on resume`: start a full test with a 1-minute limit and answer 1 of 2 questions correctly. Move the clock forward 5 minutes. `findUnfinished()` returns null, and the attempt now has `finishedAt` set and `scorePercent == 50.0`.
  - `wrongLastTimeQuestionIds uses latest answer`.
- [ ] **Step 2: Run** `flutter test test/exams/attempt_repository_test.dart`. Expected: FAIL.
- [ ] **Step 3: Implement** `AttemptRepository`. Insert the attempt and all of its answers in one transaction.
- [ ] **Step 4: Run** `flutter test`. Expected: PASS.
- [ ] **Step 5: Commit** with the message `feat: attempts with snapshots, resume and auto-finish`.

### Task 8: Mock tests (setup, runner, results)

**Files:**
- Create: `lib/exams/mock_setup_screen.dart`, `lib/exams/runner_screen.dart`, `lib/exams/results_screen.dart`, `test/exams/mock_flow_test.dart`
- Modify: `lib/router.dart`, `lib/home/home_screen.dart` (add a "Start mock test" button)

**Interfaces:**
- Consumes: `CategoryRepository.watchTree/descendantIds`, `QuestionRepository.idsInCategories`, `AttemptRepository`, `drawQuestions`, `remainingTime`, `QuestionImage`, and `SettingsRepository.defaultMockTimerMinutes` (Task 11; until then use 0).
- Produces:
  - Routes: `/mock` → `MockSetupScreen`, `/attempt/:id` → `RunnerScreen`, and `/attempt/:id/results` → `ResultsScreen`.
  - `RunnerScreen` handles both mock and full attempts, choosing its behaviour from `attempt.instantFeedback` and `attempt.type`.

**Behaviour:**
- **Mock setup:** tick categories (ticking one includes its subcategories), choose how many questions (10, 20, 30 or 50; default 20), switch the timer on or off and set its minutes, and an "Only questions I got wrong last time" switch. The screen shows "N questions available". With 0 available the Start button is disabled and shows "No questions in the chosen categories". With some but fewer than requested, it shows "Only N available — the test will have N questions". Start draws one `SectionRequest` with `sectionCategoryId: null`, calls `start(type: mock, instantFeedback: true)` and goes to the runner.
- **Runner:** shows "Question i of n", a progress bar, the time left if there's a limit, the image, the text and the options as tappable cards.
  - **Mock:** tapping an option saves it, marks it green or red, shows the correct answer, the explanation and the reference, and shows a **Next** button. The last question shows **Finish** instead.
  - **Time:** when time runs out, the attempt finishes and goes to the results. The time taken on each question is recorded from when it appeared to when it was answered.
- **Results:** the score as "x / n (p%)", pass or fail if there's a pass mark, and a breakdown by section if there's more than one section. Then a review list of each question showing your answer, the correct answer and the explanation. A "Wrong only" filter chip narrows the list.

- [ ] **Step 1: Write failing widget tests** with an in-memory database seeded with 3 questions:
  - `start disabled with no questions`: the empty category shows the message, and the Start button's `onPressed == null`.
  - `mock flow answers and finishes`: start, tap the correct option, see `find.text('Correct')`, tap Next, answer the rest, tap Finish, and see `'3 / 3 (100.0%)'` on the results.
  - `shortfall warning shown`: ask for 10 questions with 3 available, and see the "Only 3 available" text.
- [ ] **Step 2: Run** `flutter test test/exams/mock_flow_test.dart`. Expected: FAIL.
- [ ] **Step 3: Implement** the screens and routes. On cold start, `HomeScreen` calls `findUnfinished()`. If there's an unfinished attempt, it shows a "Resume test" banner linking to `/attempt/:id`.
- [ ] **Step 4: Run** `flutter test`. Expected: PASS. The owner then runs a mock test on the phone, kills the app halfway, reopens it and resumes.
- [ ] **Step 5: Commit** with the message `feat: mock tests with instant feedback and results`.

### Task 9: Full tests (templates and exam mode)

**Files:**
- Create: `lib/exams/template_repository.dart`, `lib/exams/templates_screen.dart`, `lib/exams/template_editor_screen.dart`, `test/exams/template_repository_test.dart`, `test/exams/full_flow_test.dart`
- Modify: `lib/exams/runner_screen.dart`, `lib/router.dart`, `lib/home/home_screen.dart`

**Interfaces:**
- Produces:
  - `class SectionDraft { String categoryId; int questionCount; }`
  - `class TemplateDraft { String? id; String name; int timeLimitMinutes; int passMarkPercent; List<SectionDraft> sections; }`
  - `List<String> validateTemplate(TemplateDraft d)` returns these exact messages: `'Enter a name'`, `'Time limit must be 1–600 minutes'`, `'Pass mark must be 1–100%'`, `'Add at least one section'`, `'Each section needs at least 1 question'`.
  - `TemplateRepository(AppDatabase db, DateTime Function() now)` with:
    - `save(TemplateDraft)`. Replaces the sections the same way questions replace their options. Throws `ValidationException`.
    - `delete(String id)` (soft)
    - `Future<TemplateDraft?> load(String id)`
    - `Stream<List<TestTemplate>> watchAll()`
    - `Future<List<SectionRequest>> sectionRequests(String templateId)`. Each section's candidates are the live questions in that section's category and its descendants.
  - Routes: `/full` → `TemplatesScreen`, `/full/new` and `/full/:id/edit` → `TemplateEditorScreen`.

**Behaviour:**
- **Templates screen:** lists the templates with their question total, time and pass mark. Tapping one shows a start sheet with any shortfall warnings, then starts the test with `start(type: full, instantFeedback: false, timeLimitMinutes, passMarkPercent)`.
- **Full-test runner:** no right or wrong is shown. You can move freely with Previous and Next, and flag questions. An overview grid shows every question as answered, unanswered or flagged, and tapping one jumps to it. **Submit** asks for confirmation, showing "n unanswered" if there are any. When time runs out it submits automatically.
- **Results:** shows Pass or Fail and the per-section breakdown, using the `sectionCategoryId` saved on each answer. The section names come from the category names, with "(deleted category)" as a fallback.

- [ ] **Step 1: Write failing tests:**
  - Repository: a test for each validation message; `sectionRequests` includes subcategory questions; editing a template leaves exactly the new sections.
  - Widget test `full flow hides feedback and shows pass/fail`: with 2 questions and a 50% pass mark, answer one correctly and leave one unanswered. During the test `find.text('Correct')` finds nothing. Submit shows the "1 unanswered" confirmation. The results show `'Pass'` and `'1 / 2 (50.0%)'`.
- [ ] **Step 2: Run** `flutter test test/exams`. Expected: FAIL.
- [ ] **Step 3: Implement** the repository, the screens, full-test mode in the runner, and a "Full tests" button on Home.
- [ ] **Step 4: Run** `flutter test`. Expected: PASS. The owner then builds a two-section template on the phone and sits it.
- [ ] **Step 5: Commit** with the message `feat: full test templates and exam mode`.

### Task 10: Progress and the home screen

**Files:**
- Create: `lib/progress/stats_repository.dart`, `lib/progress/progress_screen.dart`, `test/progress/stats_repository_test.dart`
- Modify: `lib/home/home_screen.dart`, `lib/router.dart`

**Interfaces:**
- Produces:
  - `class CategoryAccuracy { final String categoryId; final String name; final int correct; final int total; double get percent; }`
  - `StatsRepository(AppDatabase db)` with:
    - `Future<List<CategoryAccuracy>> accuracyByCategory()`. Counts answers in finished attempts by the question's **current** category. If the question has been deleted, it uses `categoryId` from the snapshot. Deleted categories are left out.
    - `Future<List<CategoryAccuracy>> weakest({int limit = 3, int minAnswers = 5})`. Lowest percent first, ties broken by name.
  - Route: `/progress` → `ProgressScreen`.

**Behaviour:**
- **Progress screen:** an `fl_chart` line chart of `scorePercent` over time for finished attempts, with mock and full in two colours and a legend. Below it, the accuracy for each category, sorted from lowest. Then the attempt history, newest first; tapping one opens its results.
- **Home:** from top to bottom:
  - the resume banner, if there's an unfinished test;
  - "Start mock test";
  - the list of full-test templates, where tapping one opens the same start sheet as `TemplatesScreen`, with a "Manage" link to `/full`;
  - the 3 weakest categories, each with its percentage, where tapping one opens the mock setup with that category ticked. If there's no data yet, it shows "Take a few tests to see your weak topics";
  - the last 5 scores;
  - buttons for Question bank, Progress and Settings.

- [ ] **Step 1: Write failing tests:**
  - `accuracy follows question's current category`: answer in category A, move the question to B, and B gets the count while A has none.
  - `deleted question falls back to snapshot category`.
  - `weakest ignores categories under minAnswers`.
  - `unfinished attempts excluded`.
- [ ] **Step 2: Run** `flutter test test/progress`. Expected: FAIL.
- [ ] **Step 3: Implement** the repository, the progress screen and the final home layout. Tapping a weak category goes to `/mock?category=<id>`, so `MockSetupScreen` needs to accept that query parameter.
- [ ] **Step 4: Run** `flutter test`. Expected: PASS.
- [ ] **Step 5: Commit** with the message `feat: progress stats, weakest topics and home screen`.

### Task 11: Settings and backup

**Files:**
- Create: `lib/settings/settings_repository.dart`, `lib/settings/backup_service.dart`, `lib/settings/settings_screen.dart`, `test/settings/backup_service_test.dart`
- Modify: `lib/app.dart` (theme mode from settings), `lib/exams/mock_setup_screen.dart` (default timer), `lib/router.dart`

**Interfaces:**
- Produces:
  - `SettingsRepository` (using `shared_preferences`):
    - `ThemeMode themeMode` (stored as `'system'`, `'light'` or `'dark'`), with `setThemeMode`.
    - `int defaultMockTimerMinutes` (0 = off), with `setDefaultMockTimerMinutes`.
    - `final settingsProvider` exposes changes so `LectricalApp` rebuilds.
  - `class BackupFormatException implements Exception { final String message; }`
  - `BackupService(AppDatabase db, ImageStore images, DateTime Function() now)` with:
    - `Future<File> export()`. Writes `lectrical-backup-yyyyMMdd-HHmm.zip` to the temp directory. The zip contains `data.json` and `images/<file>` for every image a live or deleted question refers to. `data.json` is `{"schemaVersion": 1, "exportedAt": "<ISO>", "tables": {"categories": [...], "questions": [...], "answerOptions": [...], "testTemplates": [...], "templateSections": [...], "attempts": [...], "attemptAnswers": [...]}}`. Every row is included, soft-deleted ones too, using Drift's generated `toJson()`.
    - `Future<void> import(File zip)`. Checks everything before changing anything. Throws `BackupFormatException` with these exact messages:
      - `'This file is not a Lectrical Learn backup'` if it isn't a zip or has no `data.json`;
      - `'This backup is from a newer version of the app'` if `schemaVersion` is newer than the current one;
      - `'This backup is damaged'` if a row won't parse.
      Once the file checks out, it deletes all rows and inserts the backup's rows in a single transaction, then replaces the images folder with the zip's images.
  - Route: `/settings` → `SettingsScreen`.

**Behaviour:**
- **Settings screen:** a theme selector and a default mock timer. **Export backup** runs `export()`, then opens the share sheet through `share_plus`. **Import backup** opens `file_picker` (`.zip`), then shows the dialog "This replaces all questions, tests and scores on this device. Continue?". If it succeeds it shows the snackbar "Backup restored". If it fails it shows the exception's message.

- [ ] **Step 1: Write failing tests:**
  - `export then import round-trips every table`: seed every table, including a soft-deleted row, export, clear the database, import, and compare the rows table by table.
  - `import rejects non-zip`, `import rejects newer schema` and `import rejects damaged row`. Each expects its exact message, and the row counts before and after are equal.
  - `export includes referenced images`.
  - These tests use a temp directory in place of the `path_provider` app folder. Give `ImageStore` an optional base-directory override in its constructor so they can.
- [ ] **Step 2: Run** `flutter test test/settings`. Expected: FAIL.
- [ ] **Step 3: Implement** the settings repository, the backup service and the settings screen, and wire in the theme mode and the default timer.
- [ ] **Step 4: Run** `flutter test`. Expected: PASS. On the phone, the owner exports a backup to Drive, deletes a question, imports the backup again and sees the question back.
- [ ] **Step 5: Commit** with the message `feat: settings and zip backup export/import`.

### Task 12: Release build on the phone

**Files:**
- Modify: `android/app/src/main/AndroidManifest.xml` (only if `image_picker` needs camera queries on the device), `README.md` (create: setup, run, build, back up the keystore)

- [ ] **Step 1: Build.** Run `flutter build apk --release`. Expected: `build\app\outputs\flutter-apk\app-release.apk` is created.
- [ ] **Step 2: Install over the debug build.** Run `flutter install --release` with the phone connected. Expected: it installs without asking to uninstall, and the questions added during development are still there. This proves the signing key is shared.
- [ ] **Step 3: Run the analyser and tests.** Run `flutter analyze`. Expected: no issues. Run `flutter test`. Expected: all pass.
- [ ] **Step 4: Write `README.md`.** Cover: the tools needed, `flutter run`, `dart run build_runner build`, the release build, where the keystore lives and why to back it up, and how to restore a backup.
- [ ] **Step 5: Commit** with the message `docs: README and release build`.
