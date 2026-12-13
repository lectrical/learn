# Learner Screens Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** One answer ring in place of every bar and dot, colours that each mean one thing, a bank page with real
Practise | Mock test tabs, and a Practise tab that narrows by BS 7671 Part → chapter → section, then topic, then your
stats, on one page whose steps fold away. The other learner screens follow the same rules, and the 2382 bank gets names
for its places.

**Architecture:** The ring's figures come from a new `AnswerTally` (from `AnswerLog`, or from one session's items).
BS 7671 places become Part → chapter → section `Tag`s, and `TagChoices` holds one chosen place beside its ticks, so the
Practise tab is a set of folding `AreaBox`es drawn from one `TagChoices`. Screens are rebuilt one at a time on those
pieces, and the old bars, dots and learning-outcome limit are deleted as each screen stops using them.

**Tech Stack:** Flutter, forui 0.28 (`FTabs`, `FTappable`, `showFSheet`), Riverpod, go_router, drift, `bank_format`
package.

**Spec:** `docs/superpowers/specs/2026-12-13-learner-screens-design.md`

## Global Constraints

- forui widgets with `AppPage`, `AppCard`, `AreaBox` and `lib/core/widgets/`. No Material widgets
  (`test/core/no_material_test.dart`). Import Material plumbing only from `package:material_ui/material_ui.dart`.
- Colours only from the palette (`context.colours`). Corners from `corners` / `cornerRadius` (4 px). Rings and dots
  stay circles.
- Colour meanings on learner screens: green = right, red = wrong, amber (`flag`) = flags, bookmarks and warnings
  (low time, time's up), blue (`hint`) = hints, `primary` = chosen, ticks, buttons, the selected tab, and answered but
  unmarked in a mock. `Area.slate` = places in the book, `Area.coral` = topics and skills, `Area.pink` = you (your
  stats, your tests). `Area.violet` isn't used on learner screens. Neighbouring boxes never share a colour.
- A number inside a ring always means % right, rounded down. "–" means nothing tried yet.
- Every figure about past answers comes from `AnswerLog`. A single session's own figures come from its items.
- Every learner screen passes `test/core/accessibility_test.dart` in every theme, light and dark. Popups close by tap
  outside, back gesture and swipe (`test/core/popups_test.dart`).
- Write the failing test first. UK English in UI text, comments, test names and commit messages.
- Plain, readable code. Drift is the only code generation.
- Commands from the repo root in PowerShell: `flutter test <path>`, `flutter analyze`. Before each commit:
  `flutter analyze` shows no issues and `flutter test` passes in full.
- Commit as `lectrical` with the noreply email. Commit messages follow the repo's style (`feat:`, `fix:`, `test:`,
  `docs:`), with the co-author line the session gives.
- Branch: `learner-screens`, cut from `where-to-look`, which this builds on (place tags, `placeLabel`, the guide).
- Task 15 needs `reference-materials/`, which exists only in the owner's main checkout `C:\git\lectrical\learn`.

## Review Focus

1. **A bank update while the Practise tab is open** removes the chosen place or all its questions. Expect the place to
   be cleared, counts to refresh and no crash. *Test: Task 7, "a bank update that removes the chosen place clears it".*
2. **A `?place=` link to a place that has no questions or doesn't exist** (an old Progress link, a typo). Expect it to
   be ignored: Where open, nothing chosen. *Test: Task 7, "a place link that finds nothing is ignored".*
3. **A bank with no places at all** (no references in the book, like the sample bank). Expect no Where box, Topic open
   first and Start working. *Test: Task 7, "a bank with no places starts on Topic".*
4. **Results for a session whose questions have no place, or whose bank is gone.** Expect an "Elsewhere" row and bare
   place names ("Chapter 41"), with no crash. *Test: Task 10, "results still show when the bank has gone".*
5. **A mock test's ring giving away right and wrong before the end.** Expect a plain violet "answered" ring with no
   number and no right/wrong in its words. *Test: Task 9, "a mock test's ring shows only how many are answered".*

---

### Task 1: AnswerTally, the ring's figures

**Files:**
- Modify: `lib/modules/mcq/data/answer_log.dart`
- Test: `test/modules/mcq/data/answer_tally_test.dart`

**Interfaces:**
- Produces:
  ```dart
  class AnswerTally {
    const AnswerTally({required int right, required int wrong, required int notTried});
    factory AnswerTally.ofItems(Iterable<SessionItem> items); // chosenIndex null → notTried; isCorrect true → right; else wrong
    final int right, wrong, notTried;
    int get total;            // right + wrong + notTried
    bool get tried;           // right + wrong > 0
    int get percentRight;     // right * 100 ~/ total; 0 when total is 0
    String words({String notTried = 'not tried'}); // '130 right · 50 wrong · 525 not tried'; the last part only when > 0
    String get spoken;        // '18% right: 130 right, 50 wrong, 525 not tried', or 'Not tried yet: 40 questions'
  }
  // on AnswerLog:
  AnswerTally tally(Set<String> ids); // each id once, by its latest answer
  ```

- [ ] **Step 1: Write the failing tests** using `run()` and `ans()` from `test/modules/mcq/tags/tags_helpers.dart`:

```dart
test('a question counts by its latest answer', () {
  final log = AnswerLog([...run('a', 'wr'), ...run('b', 'rw'), ...run('c', 'r')]);
  final t = log.tally({'a', 'b', 'c', 'd'});
  expect((t.right, t.wrong, t.notTried), (2, 1, 1));
});
test('% right is rounded down and never flatters', () {
  expect(const AnswerTally(right: 2, wrong: 0, notTried: 1).percentRight, 66);
  expect(const AnswerTally(right: 0, wrong: 0, notTried: 0).percentRight, 0);
});
test('words and spoken words', () {
  const t = AnswerTally(right: 130, wrong: 50, notTried: 525);
  expect(t.words(), '130 right · 50 wrong · 525 not tried');
  expect(const AnswerTally(right: 43, wrong: 17, notTried: 0).words(), '43 right · 17 wrong');
  expect(const AnswerTally(right: 1, wrong: 0, notTried: 2).words(notTried: 'not answered'), '1 right · 0 wrong · 2 not answered');
  expect(t.spoken, '18% right: 130 right, 50 wrong, 525 not tried');
  expect(const AnswerTally(right: 0, wrong: 0, notTried: 40).spoken, 'Not tried yet: 40 questions');
});
test('answers to questions outside the set are ignored', () {
  expect(AnswerLog(run('x', 'r')).tally({'a'}).notTried, 1);
});
```

Add a test, "a session's items count right, wrong and not answered", that builds three `SessionItem`s (right, wrong,
`chosenIndex: null`) and expects `(1, 1, 1)` from `AnswerTally.ofItems`.

- [ ] **Step 2: Run them to make sure they fail**

Run: `flutter test test/modules/mcq/data/answer_tally_test.dart`
Expected: FAIL (`AnswerTally` isn't defined)

- [ ] **Step 3: Implement `AnswerTally` and `AnswerLog.tally` in `answer_log.dart`**

- [ ] **Step 4: Run the tests and make sure they pass**

Run: `flutter test test/modules/mcq/data/answer_tally_test.dart`
Expected: PASS

- [ ] **Step 5: Commit** `feat: count right, wrong and not tried for the answer ring`

---

### Task 2: The AnswerRing widget

**Files:**
- Create: `lib/modules/mcq/learn/widgets/answer_ring.dart`
- Test: `test/modules/mcq/learn/answer_ring_test.dart`

**Interfaces:**
- Consumes: `AnswerTally` (Task 1).
- Produces:
  ```dart
  class AnswerRing extends StatelessWidget {
    const AnswerRing({super.key, required this.tally, this.size = 34, this.showNumber = true, this.marked = true});
    final AnswerTally tally;
    final double size;      // 34 rows, 56 cards, 96 results, 26 headers
    final bool showNumber;  // headers pass false
    final bool marked;      // false in a mock in progress: answered (right + wrong) drawn in primary, no right/wrong
  }
  ```
  The number is `percentRight` with `%` added when `size >= 80`, or `–` when `!tried`. The semantics label is
  `tally.spoken` when marked, otherwise `'${tally.right + tally.wrong} of ${tally.total} answered'`. The painter draws
  a full track in `c.border`, then a green (`c.correct`) arc from the top, clockwise, for `right / total`, then a
  thinner red (`c.wrong`) arc for `wrong / total`, at about 0.12 × size and 0.07 × size wide. Unmarked rings draw one
  `c.primary` arc for answered.

- [ ] **Step 1: Write the failing tests**
  - "shows % right in the middle": `AnswerRing(tally: AnswerTally(right: 130, wrong: 50, notTried: 525))` →
    `find.text('18')`, and `find.bySemanticsLabel('18% right: 130 right, 50 wrong, 525 not tried')`.
  - "shows – before anything is tried": `notTried: 40` only → `find.text('–')`.
  - "a big ring adds %": `size: 96`, right 43 / wrong 17 → `find.text('71%')`.
  - "a header ring has no number": `showNumber: false` → no `Text` under the ring.
  - "an unmarked ring says only how many are answered": `marked: false`, right 1, wrong 1, notTried 3 →
    `find.bySemanticsLabel('2 of 5 answered')`, and no label containing `right`.

- [ ] **Step 2: Run them to make sure they fail**

Run: `flutter test test/modules/mcq/learn/answer_ring_test.dart`
Expected: FAIL (`AnswerRing` isn't defined)

- [ ] **Step 3: Implement `AnswerRing` with a `CustomPainter`**, wrapped in `Semantics(label: …, excludeSemantics: true)`

- [ ] **Step 4: Run the tests and make sure they pass**

- [ ] **Step 5: Commit** `feat: the answer ring`

---

### Task 3: Places as Part → chapter → section tags

**Files:**
- Modify: `lib/modules/mcq/tags/book_tags.dart`
- Modify: `test/helpers/fixture_bank.dart` (add the questions below to a new `placedLevelsBank()`, and leave `placedBank()` unchanged)
- Test: `test/modules/mcq/tags/book_tags_test.dart`

**Interfaces:**
- Produces:
  - `BookTags.tags` returns **Part** tags (`id: 'book-4'`, `title: placeLabel(bank, '4')`) with chapter children
    (`'book-41'`), which have section children (`'book-411'`). In Part 7, sections (`'book-701'`) are the Part's
    children. A tag's `questionIds` hold every question placed anywhere under it, including questions placed at its
    own level with no deeper place. Parts, chapters and sections are sorted by number. Only places with questions are
    included.
  - `String placeIdOf(Tag tag)`: `'book-41'` → `'41'`.
  - `List<Tag> placePath(List<Tag> tags, String tagId)`: the chain from Part to that tag (`[book-4, book-41]`), or
    `[]` when not found.

- [ ] **Step 1: Write the failing tests** in `book_tags_test.dart`. Replace "chapters with questions become tags with
  their sections", using `placedBank()` (refs 411.3.3, 433.1.1, 461.1, 523.1, 533.1.1, 537.2.1):

```dart
test('Parts hold their chapters, and chapters their sections', () {
  expect(tags.map((t) => t.id), ['book-4', 'book-5']);
  final p4 = tags.first;
  expect(p4.title, 'Part 4 · Protection for safety');
  expect(p4.questionIds, {'q-50000000', 'q-50000001', 'q-50000002'});
  expect(p4.children.map((t) => t.id), ['book-41', 'book-43', 'book-46']);
  final c43 = p4.children[1];
  expect(c43.title, 'Chapter 43 · Protection against overcurrent');
  expect(c43.children.map((t) => (t.id, t.title)), [('book-433', 'Section 433 · Overload')]);
});
```

  Using `placedLevelsBank()` (questions with references `BS 7671 Chapter 42`, `BS 7671 Reg 701.410.3`, and one with
  `find.place: '8'`):
  - "a question placed at a chapter with no section is in the chapter and its Part": it's in `book-4` and `book-42`,
    and `book-42` has no children.
  - "Part 7 sections sit straight under the Part": `book-7`'s children are `['book-701']`, and `book-701` has no
    children.
  - "a question placed only at a Part is in that Part": `book-8` has the question and no children.
  - "placePath gives the Part, chapter and section": `placePath(tags, 'book-433').map((t) => t.id)` is
    `['book-4', 'book-43', 'book-433']`, and `placePath(tags, 'book-99')` is empty.
  - Keep "questions with no place are in no book tag", but search the whole tree, not one level down.

- [ ] **Step 2: Run them to make sure they fail**

Run: `flutter test test/modules/mcq/tags/book_tags_test.dart`
Expected: FAIL (the top level is chapters, not Parts)

- [ ] **Step 3: Rewrite `BookTags.tags`, and add `placeIdOf` and `placePath`**

- [ ] **Step 4: Run the tests and make sure they pass.** Then run `flutter test`: nothing else reads book tags yet.

- [ ] **Step 5: Commit** `feat: book places as Parts, chapters and sections`

---

### Task 4: One chosen place in TagChoices

**Files:**
- Modify: `lib/modules/mcq/tags/tag_choices.dart`
- Test: `test/modules/mcq/tags/tag_choices_test.dart`

**Interfaces:**
- Consumes: book tags shaped as in Task 3.
- Produces (on `TagChoices`; the `limit` stays until Task 7):
  ```dart
  Tag? get place;                      // the chosen place, or null
  TagChoices choosePlace(Tag? tag);    // replaces the place; null clears it
  Set<String> idsFor(Tag tag);         // what this row would give under the other choices; count(tag) == idsFor(tag).length
  List<Tag> narrower(Tag place);       // place.children with count > 0
  bool canNarrow(TagGroup group);      // ≥ 2 top-level tags in group with count > 0, or chosenIn(group) > 0
  List<Tag> get chosenTags;            // the place first, then ticked rows in screen order; a fully ticked big topic as itself
  ```
  - `matching` and every count also narrow by `place.questionIds` (its own ids, not its smallest rows).
  - `chosenIn(TagGroup.book)` is 1 with a place, else 0.
  - `clear()` clears the place.
  - `withTags` keeps the place by id when it still exists and still has usable questions, and drops it otherwise.
  - `chosenTitles` becomes `chosenTags.map((t) => t.title)`.
  - The never-empty rule: after `choosePlace`, stats, difficulty and skills give way as now, and then any ticked
    topic left with no questions in the new place is unticked. Topics give way only to a place just chosen.
  - `toggle` is never called with a book tag (`assert`).

- [ ] **Step 1: Write the failing tests.** Add these places beside the existing `tag()` fixtures, and a
  `placed([...])` builder over `[...tags, p4, p5]`:

```dart
final s411 = tag('book-411', TagGroup.book, {'1'});
final s415 = tag('book-415', TagGroup.book, {'2'});
final c41 = tag('book-41', TagGroup.book, {'1', '2', '3'}, [s411, s415]); // '3' has no section
final p4 = tag('book-4', TagGroup.book, {'1', '2', '3'}, [c41]);
final c53 = tag('book-53', TagGroup.book, {'4', '5'});
final p5 = tag('book-5', TagGroup.book, {'4', '5'}, [c53]);
```

  - "choosing a place keeps only its questions": `choosePlace(p4).matching` is `{'1','2','3'}`.
  - "a chapter keeps its questions that have no section": `choosePlace(c41).matching` contains `'3'`.
  - "choosing another place replaces the first": after `p4` then `p5`, `place` is `p5` and `matching` is `{'4','5'}`.
  - "clearing the place matches everything again": `choosePlace(p4).choosePlace(null).matching` is `all`.
  - "a topic narrows the places": with `fire` ticked, `count(p4)` is 0 and `count(p5)` is 2.
  - "a place narrows the topics": with `p4`, `count(fire)` is 0 and `idsFor(bonding)` is `{'1','2'}`.
  - "choosing a place unticks a topic with none there": `toggle(fire)` then `choosePlace(p4)` gives
    `isOn(fire) == false` and `matching == {'1','2','3'}`.
  - "clear clears the place too".
  - "new tags keep the place by id, or drop it when it has gone".
  - "chosenTags lists the place first, then a whole topic by its own name": `choosePlace(p4)` then `toggle(earthing)`
    gives `[p4, earthing]`.
  - "narrower lists only children with questions".
  - "canNarrow needs two rows with questions, or something chosen": with `p5`, `canNarrow(TagGroup.topics)` is false
    (only fire has questions), and it's true again once fire is ticked.
  - Extend "random choices never find nothing" so it also chooses random places (including null).

- [ ] **Step 2: Run them to make sure they fail**

Run: `flutter test test/modules/mcq/tags/tag_choices_test.dart`
Expected: FAIL (`choosePlace` isn't defined)

- [ ] **Step 3: Implement the place in `TagChoices`.** Hold it beside `_chosen` (for example `Tag? _place`); the
  builder decides how.

- [ ] **Step 4: Run the tests and make sure they pass.** Then run `flutter test`.

- [ ] **Step 5: Commit** `feat: choose one place in the book alongside tag choices`

---

### Task 5: The bank page with Practise | Mock test tabs

**Files:**
- Create: `lib/modules/mcq/learn/bank_page.dart`
- Rename: `lib/modules/mcq/learn/practice_setup_screen.dart` → `practise_tab.dart` (class `PractiseTab`, no `AppPage`;
  its footer moves to the bottom of its own `Column`)
- Rename: `lib/modules/mcq/learn/mock_setup_screen.dart` → `mock_tab.dart` (class `MockTab`, no `AppPage`)
- Delete: `lib/modules/mcq/learn/bank_screen.dart`
- Modify: `lib/modules/mcq/mcq_module.dart`, and every import of the renamed files
- Test: `test/modules/mcq/learn/bank_page_test.dart`. Rename `practice_setup_test.dart` → `practise_tab_test.dart`
  (same tests, still passing). Update `accessibility_test.dart`, `popups_test.dart` and `practise_buttons_test.dart`
  wherever they expected the old bank page.

**Interfaces:**
- Produces:
  ```dart
  enum BankTab { practise, mock }
  class BankPage extends ConsumerWidget {
    const BankPage({super.key, required this.bankId, this.tab = BankTab.practise, this.place, this.filter, this.sectionIds});
  }
  class PractiseTab extends ConsumerStatefulWidget { const PractiseTab({super.key, required this.bankId, this.sectionIds, this.filter}); }
  class MockTab extends ConsumerStatefulWidget { const MockTab({super.key, required this.bankId}); }
  ```
  - Routes: `/mcq/bank/:bankId` and `/mcq/bank/:bankId/practice` build `BankPage(tab: practise)` with `filter` and
    `sections` from the query. `/mcq/bank/:bankId/mock` builds `BankPage(tab: mock)`.
  - `BankPage` is an `AppPage` titled with the bank's title. Its body is `FTabs` with the entries "Practise" and
    "Mock test", starting on `tab`. A missing bank shows "This bank is not available."
  - `place` is accepted but unused until Task 7. `sectionIds` goes in Task 7.

- [ ] **Step 1: Write the failing tests** in `bank_page_test.dart`:
  - "a bank opens on the Practise tab": `/mcq/bank/b` → `find.byKey(const Key('start-practice'))` present, and the
    "Practise" tab is selected (`tester.getSemantics(find.text('Practise')).flagsCollection.isSelected`, or forui's
    selected state).
  - "/mock opens the Mock test tab": `/mcq/bank/b/mock` → `find.text('Custom mock')`.
  - "tapping Mock test switches tabs on the same page": then `find.text('Custom mock')`, and
    `find.byType(BankPage)` is still one.
  - "the bank page no longer lists the learning outcomes": `/mcq/bank/b` → `find.byIcon(FLucideIcons.play)` finds
    nothing (each outcome row had a play icon).

- [ ] **Step 2: Run them to make sure they fail**

Run: `flutter test test/modules/mcq/learn/bank_page_test.dart`
Expected: FAIL (`BankPage` isn't defined)

- [ ] **Step 3: Build `BankPage`, rename and convert the two screens to tab bodies, and update the routes**

- [ ] **Step 4: Run the tests, then `flutter test` and `flutter analyze`**
Expected: all pass, no issues

- [ ] **Step 5: Commit** `feat: Practise and Mock test as real tabs on a bank's page`

---

### Task 6: FoldBox, a box that folds to one line

**Files:**
- Create: `lib/core/widgets/fold_box.dart`
- Modify: `lib/core/widgets/area_box.dart` (an optional `action` widget at the right of the heading)
- Test: `test/core/fold_box_test.dart`

**Interfaces:**
- Produces:
  ```dart
  // AreaBox gains: final Widget? action;
  class FoldBox extends StatelessWidget {
    const FoldBox({super.key, required this.area, required this.title, required this.open, required this.onOpen,
        this.folded, this.action, required this.children});
    final Area area;
    final String title;
    final bool open;            // open: an AreaBox with [children]
    final VoidCallback onOpen;  // tapping the folded box
    final Widget? folded;       // folded with something chosen: shown under the heading; null → one line "title  Any  ›"
    final Widget? action;       // passed to AreaBox's heading
    final List<Widget> children;
  }
  ```
  - Folded with nothing chosen: one tappable line at least 48 px high, washed and edged in the area's colour, with
    semantics `'$title: any'` and a button role.
  - Folded with `folded`: the heading (itself tappable, calling `onOpen`) and `folded` under it.

- [ ] **Step 1: Write the failing tests**
  - "folded with nothing chosen is one line that opens": tapping `find.bySemanticsLabel('Topic: any')` calls `onOpen`,
    and `find.text('Any')` is shown.
  - "open shows its children under the heading".
  - "folded with something chosen shows it under the heading".
  - "the heading action can be tapped".
  - "it meets the tap target and label guidelines": `expectLater(tester, meetsGuideline(androidTapTargetGuideline))`
    and `labeledTapTargetGuideline`.

- [ ] **Step 2: Run them to make sure they fail**

Run: `flutter test test/core/fold_box_test.dart`
Expected: FAIL

- [ ] **Step 3: Implement `FoldBox`, and `AreaBox.action`**

- [ ] **Step 4: Run `test/core/fold_box_test.dart` and `test/core/area_box_test.dart`**
Expected: PASS

- [ ] **Step 5: Commit** `feat: a box that folds to one line`

---

### Task 7: The Practise tab, layout A

**Files:**
- Modify: `lib/modules/mcq/learn/practise_tab.dart` (rewrite)
- Create: `lib/modules/mcq/learn/widgets/place_box.dart` (the Where in the book box and its `PlaceRow`)
- Modify: `lib/modules/mcq/learn/widgets/tag_row.dart` (`AnswerTally? tally` replaces `TopicLabel? label`, drawn as
  a 34 px `AnswerRing`)
- Modify: `lib/modules/mcq/learn/mcq_providers.dart` (`PracticeData.labels` goes)
- Modify: `lib/modules/mcq/tags/tag_choices.dart` (the `limit`, `withoutLimit` and `limit:` on `withTags` go)
- Modify: `lib/modules/mcq/learn/bank_page.dart` (drop `sectionIds`, pass `place` through), `mcq_module.dart` (a
  `place` query parameter, no `sections`)
- Modify: `lib/modules/mcq/learn/progress_screen.dart` (the "Weakest sections" list goes, since it linked to sections)
- Delete: `lib/modules/mcq/learn/widgets/label_dot.dart`
- Test: `test/modules/mcq/learn/practise_tab_test.dart` (rewrite), `test/modules/mcq/tags/tag_choices_test.dart`
  (remove the limit tests), `test/core/accessibility_test.dart` (`?sections=s` becomes `?place=4` on the placed
  bank; add "practise tab with a place chosen"), `test/modules/mcq/learn/progress_screen_test.dart` (no weakest list)

**Interfaces:**
- Consumes: `AnswerTally`/`AnswerLog.tally` (1), `AnswerRing` (2), `placeIdOf`/`placePath` (3), `TagChoices.place`,
  `choosePlace`, `idsFor`, `narrower`, `canNarrow`, `chosenTags` (4), `FoldBox` (6).
- Produces:
  ```dart
  class PractiseTab extends ConsumerStatefulWidget { const PractiseTab({super.key, required this.bankId, this.place, this.filter}); }
  void openPractice(BuildContext context, String bankId, {String? filter, String? place}); // ?place=41
  String practiceTitle(Bank bank, TagChoices choices); // 'Part 4 › RCD protection'; nothing chosen → bank.meta.title
  // place_box.dart, reused by Progress (Task 11):
  class PlaceRow extends StatelessWidget {
    const PlaceRow({super.key, required this.bank, required this.tag, required this.count, required this.tally, required this.onTap});
  }
  ```
  - `practiceTitle` starts with `placeName(placeIdOf(place))` when there's a place, then the other `chosenTags`
    titles joined with `', '`, with ` › ` between the two parts.
  - Boxes, top to bottom:
    - **Where in the book**: `Area.slate`, shown when the bank has book tags.
    - **Topic**: `Area.coral`, shown when `canNarrow` holds for topics, skills or difficulty. Skills and How hard
      appear under subheadings inside the same box.
    - **Your stats**: `Area.pink`, always shown. Its rows have no ring.
  - At most one box is open. Choosing a place folds Where and opens Topic if it's shown. Ticking doesn't fold a box.
  - **What opens first:**
    - `filter` that finds something → Your stats.
    - Otherwise `place` that finds something → that place chosen, and Topic open if it's shown.
    - Otherwise Where, or else Topic, or else Your stats, whichever is shown first.
  - **Where open:** one `PlaceRow` per place in the current list: ring, `placeName` in bold, the outline title under it
    (`bank.bookEntry(id)?.title`), and the count. The list is the Parts, or `narrower(place)` after "Narrow to…".
  - **Where folded with a place:**
    - A ring for `idsFor(place)`.
    - The path, each step tappable to go back to it (`'Part 4'`, `' › '`, `'Chapter 41'`), with the deepest outline
      title under it.
    - An ✕ with semantics "Clear place".
    - "Narrow to a chapter ›" or "Narrow to a section ›", only when `narrower(place).length >= 2`.
  - The heading action (a map icon, semantics "How the book is laid out") shows only when `bank.guide` isn't empty,
    and pushes `/mcq/bank/<id>/guide`.
  - **Every row:** count = `choices.count(row)`, and ring = `log.tally(choices.idsFor(row))`.
  - **Footer:**
    - A `Wrap` of chips, one per `chosenTags` entry: `placeName` for the place, the title otherwise. Each chip is
      tappable, with semantics "Remove <name>", and clears that choice.
    - Today's options line, "n of N questions" note and Start button (`Key('start-practice')`).
    - "Clear all" moves into the chips row.
  - Start uses `practiceTitle` as the session title.

- [ ] **Step 1: Write the failing tests** in `practise_tab_test.dart`. Add a fixture `whereBank()`: topics RCD
  protection (`rcd`), Automatic disconnection (`adis`), Overcurrent protection (`oc`), Fire (`fire`), Bathrooms
  (`bath`) and Definitions (`defs`), with outline titles for `4`, `41`, `5` and `7`:

  | id | reference | topic |
  |---|---|---|
  | a1 | BS 7671 Reg 411.3.3 | rcd |
  | a2 | BS 7671 Reg 415.1.1 | rcd |
  | a3 | BS 7671 Reg 411.4.5 | adis |
  | a4 | BS 7671 Reg 433.1.1 | oc |
  | a5 | BS 7671 Reg 531.3.3 | rcd |
  | a6 | BS 7671 Chapter 42 | fire |
  | a7 | BS 7671 Reg 701.411.3.3 | bath |
  | a8 | (none) | defs |

  - "opens with Where in the book listing the Parts": `Part 4`, `Part 5` and `Part 7` are shown, and
    `find.bySemanticsLabel('Topic: any')` is too.
  - "choosing Part 4 folds Where and opens Topic with only Part 4's topics": after tapping `Part 4`, the topics are
    RCD protection, Automatic disconnection, Overcurrent protection and Fire. Bathrooms and Definitions aren't shown.
  - "Part 4 then RCD protection gives 2 questions": `find.text('Practise 2 questions')`.
  - "Narrow to a chapter lists only that Part's chapters": `Chapter 41`, `Chapter 42` and `Chapter 43`, and no
    `Part 5`. Tapping `Chapter 41` shows the path `Part 4 › Chapter 41` and the topics RCD protection (2) and
    Automatic disconnection (1).
  - "tapping Part 4 in the path goes back to all of Part 4".
  - "a chapter keeps its questions with no section": Part 4 › Chapter 42 → `Practise 1 question`.
  - "✕ clears the place": `find.bySemanticsLabel('Clear place')`, then all 8 questions.
  - "Topic is hidden when it can't narrow": Part 7 → no `Topic` heading, and `Practise 1 question`.
  - "ticking a topic first shrinks the Parts": open Topic, tick RCD protection → Where lists Part 4 (2) and Part 5 (1),
    and not Part 7.
  - "ticking keeps the Topic box open": tick two topics, and both rows stay visible.
  - "Your stats is folded until tapped, and its rows have no ring".
  - "a chip removes its choice": tap `find.bySemanticsLabel('Remove RCD protection')`.
  - "starting titles the session by what was chosen": Part 4 and RCD → the session title is
    `'Part 4 › RCD protection'`.
  - "a row's ring is for the questions it would give": with a1 right and a2 wrong (seeded with the existing
    `answered()` helper), Part 4 and Topic open → `find.bySemanticsLabel('50% right: 1 right, 1 wrong')`.
  - "place=41 opens with Chapter 41 chosen and Topic open".
  - "a place link that finds nothing is ignored": `?place=99` → Where open, nothing chosen.
  - "a bank update that removes the chosen place clears it": choose Part 7, replace the bank without a7, settle →
    Where open with no place, and no exception.
  - "a bank with no places starts on Topic": `practiceBank()` → no `Where in the book`, and the Topic rows are visible.
  - "the guide button shows when the bank has a guide, and opens it".
  - Keep and adapt the existing tests:
    - big topics open, and their box ticks all;
    - counts and the button follow the choices;
    - a topic with none is not listed;
    - a ticked topic stays listed;
    - skills and stats with none are hidden;
    - more than the limit says "of 43";
    - the options popups;
    - filter=wrong and filter=bookmarked, with and without matches (these now open Your stats);
    - no answers yet shows the stats message;
    - a bank update drops a ticked topic;
    - starting uses the chosen questions, and the options;
    - labels are never shown;
    - fits with large text.
  - Delete the section-link tests and "the circle says how well the topic is going".

- [ ] **Step 2: Run them to make sure they fail**

Run: `flutter test test/modules/mcq/learn/practise_tab_test.dart`
Expected: FAIL

- [ ] **Step 3: Rewrite `PractiseTab` and add `place_box.dart`.** Remove the limit from `TagChoices` and its tests,
  remove `labels` and `LabelDot`, and update the route, `BankPage` and the Progress screen.

- [ ] **Step 4: Run the tests, then `flutter test` and `flutter analyze`**
Expected: all pass, no issues

- [ ] **Step 5: Commit** `feat: narrow practice by Part, chapter and section, then topic and stats`

---

### Task 8: Home

**Files:**
- Modify: `lib/modules/mcq/learn/mcq_home_screen.dart`
- Test: `test/modules/mcq/learn/home_test.dart` (new). Update `practice_flow_test.dart` ("pause then leave shows
  continue card on home").

**Interfaces:**
- Consumes: `answerLogProvider`, `AnswerLog.tally`, `AnswerTally.ofItems`, `AnswerRing`.
- Changes:
  - `_withBank`, the "Which bank?" sheet and the Practise, Mock test and Review mistakes buttons go, and so does the
    History tile.
  - **Bank card:** the title, a words line, and an `AnswerRing(size: 56)` for all the bank's question ids, with no
    colour stripe. The words line is `tally.words()`, or `'Not started · N questions'` when nothing has been tried.
    Tapping pushes `/mcq/bank/<id>`.
  - **Resume card:** an `AnswerRing(tally: AnswerTally.ofItems(items), size: 34, showNumber: false, marked: practice)`.
    The first line reads `'Resume practice · Question 5 of 20'` (or `'Resume mock test · …'`), and the second line is
    the session title.

- [ ] **Step 1: Write the failing tests**
  - "a bank card says right, wrong and not tried, with a ring": seed a1 right and a2 wrong on `practiceBank()` →
    `find.text('1 right · 1 wrong · 4 not tried')`.
  - "a bank not started says so": `find.text('Not started · 6 questions')`.
  - "home has no Practise, Mock test, Review mistakes or History": none of the four texts is found, and Progress and
    Settings are.
  - "tapping a bank opens its Practise tab".
  - "the resume card shows the session's ring and title".

- [ ] **Step 2: Run them to make sure they fail.** Step 3: Implement. Step 4: Run `flutter test` and
  `flutter analyze`.

- [ ] **Step 5: Commit** `feat: a simpler home with answer rings`

---

### Task 9: Question and Review screens

**Files:**
- Modify: `lib/core/widgets/app_page.dart` (`final Widget? titleLeading;`, shown before the title text with an 8 px
  gap)
- Modify: `lib/modules/mcq/learn/session_screen.dart`, `lib/modules/mcq/learn/results_screen.dart` (`ReviewScreen`
  only)
- Test: `test/modules/mcq/learn/session_header_test.dart` (new). Update the tests that expect the title
  `'Question N of M'`, such as `practice_flow_test.dart`, `mock_flow_test.dart` and `results_feedback_test.dart`.

**Interfaces:**
- Changes:
  - **Session:** `AppPage(title: '${_index + 1} of $n', titleLeading: AnswerRing(tally: AnswerTally.ofItems(view.items),
    size: 26, showNumber: false, marked: !_isMock))`. The `ProgressBar` goes.
  - **Timer strip** (`Key('timer-strip')`): `c.selected` normally. Under 5 minutes it's `c.tint(c.flag)`, with the
    icon in `c.flag` and the text in `c.text` so it stays readable.
  - **Review:** the same ring (marked) and the title `'N of M'` (or `'Wrong answer N of M'`), with no bar. One line
    above the pages reads `'Time taken: 12:34 · Hints used: 2'` (hints only in practice), from
    `score(...)`/`view.clock`, as Results has it today.

- [ ] **Step 1: Write the failing tests**
  - "the question screen shows a ring and 1 of 2, not a bar": `find.byType(AnswerRing)` finds one, and
    `find.text('1 of 2')`.
  - "a practice ring fills as you answer": answer the first question right →
    `find.bySemanticsLabel('50% right: 1 right, 0 wrong, 1 not tried')`.
  - "a mock test's ring shows only how many are answered": answer one in a mock →
    `find.bySemanticsLabel('1 of 2 answered')`, and no semantics label containing `right`.
  - "low time turns the strip amber, not red": a mock with 4 minutes left → the strip's colour is
    `palette.tint(palette.flag)`.
  - "review shows time taken once at the top".

- [ ] **Step 2: Run them to make sure they fail.** Step 3: Implement. Step 4: Run `flutter test` and
  `flutter analyze`.

- [ ] **Step 5: Commit** `feat: answer rings on the question and review screens, amber for low time`

---

### Task 10: Results

**Files:**
- Create: `lib/modules/mcq/engine/wrong_places.dart`
- Modify: `lib/modules/mcq/learn/results_screen.dart` (`ResultsScreen`)
- Delete: `lib/modules/mcq/learn/widgets/question_feedback.dart`, if nothing else uses it once Results stops
- Test: `test/modules/mcq/engine/wrong_places_test.dart` (new), `test/modules/mcq/learn/results_feedback_test.dart`
  (rewrite the Results parts; keep the Review tests)

**Interfaces:**
- Produces:
  ```dart
  class WrongPlace {
    const WrongPlace({required this.placeId, required this.indexes, required this.firstWrong, required this.tally});
    final String? placeId;   // chapter id (section id in Part 7, Part id if placed only at a Part); null = Elsewhere
    final List<int> indexes; // positions in the session
    final int firstWrong;    // first position not answered right
    final AnswerTally tally; // from those items
    int get wrong => tally.wrong + tally.notTried;
  }
  List<WrongPlace> wrongPlaces(List<SessionItem> items, List<QuestionSnapshot> snapshots);
  ```
  - Only places with `wrong > 0`, sorted by `wrong` descending, then `tally.percentRight` ascending, with Elsewhere
    always last. The key is `placeFromId(snapshot.place)` → `chapter ?? part`.
- **Screen:**
  - **Top:** `StatusBox(status: c.flag)` for "Time's up". Then an `AnswerRing(size: 96)` for
    `AnswerTally.ofItems(view.items)`, the line `tally.words(notTried: 'not answered')`, and, for a mock, the chip
    `'✓ Pass · needed 60%'` / `'✕ Fail · needed 60%'` in a correct- or wrong-coloured `StatusBox`.
  - **Where you went wrong:** an `AreaBox(area: Area.slate)` of rows: ring, `placeLabel(bank, id)` (or
    `placeName(id)` when the bank has gone; `'Elsewhere'` for null), and `'6 wrong'`. Each row pushes
    `/mcq/session/<id>/review?q=<firstWrong>`. It shows the first three rows, then an `'N more places ›'` row that
    shows the rest. The box is hidden when nothing was wrong.
  - **Buttons:** `'Review answers'` (outline, `/review`) and `'Practise the N'`, which uses the existing
    `_practiseMistakes`. The second is hidden when nothing was wrong. "Review wrong" goes.
  - Time taken and hints used go from Results (Task 9 put them in Review).

- [ ] **Step 1: Write the failing tests**
  - Engine: "groups by chapter, worst first"; "Part 7 groups by section"; "places with nothing wrong are left out";
    "questions with no place come last as Elsewhere"; "an unanswered question counts as wrong".
  - Screen:
    - "results show one ring and right and wrong": `find.text('1 right · 1 wrong')`;
    - "where you went wrong lists places worst first, three then more";
    - "a place row opens review at its first wrong question";
    - "Practise the N starts practice on the wrong ones";
    - "nothing wrong hides the box and the button";
    - "time's up is amber";
    - "results still show when the bank has gone" (delete the bank from the harness → `Chapter 41` with no name, and
      no exception).

- [ ] **Step 2: Run them to make sure they fail.** Step 3: Implement. Step 4: Run `flutter test` and
  `flutter analyze`.

- [ ] **Step 5: Commit** `feat: results show one ring and where you went wrong`

---

### Task 11: Progress

**Files:**
- Modify: `lib/modules/mcq/learn/progress_screen.dart` (rewrite the body; keep `_MockChart` and `_FindingYourWay`)
- Delete: `lib/modules/mcq/data/stats_repository.dart`, plus `bankStatsProvider` in `mcq_providers.dart`. Its
  `invalidate` calls in `bank_source_settings.dart` and `mcq_settings_screen.dart` invalidate `answerLogProvider`
  instead.
- Test: `test/modules/mcq/learn/progress_screen_test.dart` (rewrite the Progress tests; keep the Settings ones that
  live there)

**Interfaces:**
- **Screen, top to bottom:**
  1. The bank pills, as today.
  2. An `AppCard` with an `AnswerRing(size: 56)`, the title and `tally.words()`.
  3. **Where in the book** (`AreaBox(Area.slate)`): `PlaceRow`s from Task 7 for the Parts. Tapping a Part lists its
     chapters, with an `'‹ All Parts'` row first. Tapping a chapter calls `openPractice(context, bankId, place: id)`.
  4. **Mock tests** (`AreaBox(Area.pink)`): `_MockChart`, then `'All N tests ›'` pushing `/mcq/history`, or "Sit a mock
     test to see your scores here."
  5. **Finding your way:** a `FoldBox(area: Area.slate)`, folded until tapped, holding today's rows, and hidden until
     there are picks.
- **Removed:** By section, `_AccuracyRow`, the History list and `_EndedEarly`.

- [ ] **Step 1: Write the failing tests**
  - "progress shows the bank's ring and words".
  - "a Part opens its chapters, and a chapter opens Practise on it": the route becomes `/mcq/bank/placed/practice?place=43`.
  - "mock tests show the chart, and All N tests opens History".
  - "finding your way stays folded until tapped".
  - "there are no bars, By section or history list": `find.text('By section')` and `find.text('History')` find nothing.

- [ ] **Step 2: Run them to make sure they fail.** Step 3: Implement. Step 4: Run `flutter test` and
  `flutter analyze`.

- [ ] **Step 5: Commit** `feat: a shorter Progress screen built on places and rings`

---

### Task 12: Mock test tab

**Files:**
- Modify: `lib/modules/mcq/learn/mock_tab.dart`
- Test: `test/modules/mcq/learn/mock_tab_test.dart` (new), `test/core/popups_test.dart` (the Make your own sheet)

**Interfaces:**
- Produces: `String paperLine(TestTemplate t)` → `'60 questions · 2 h · pass 60%'`. Minutes are formatted as `45 min`,
  `2 h` or `1 h 30 min`.
- **Screen:**
  - **Practice papers** (`AreaBox(Area.pink)`): one row per `bank.tests` entry, with the bold title, `paperLine`,
    and `'Last time: 72% · passed'` (or `failed`) from the latest finished mock session of this bank whose `testId`
    is the paper's id. Then a Start button.
  - **Answer order:** the pills stay, below the box.
  - **Make your own:** a plain tappable row with a chevron, opening `showFSheet` with today's custom controls
    (outcomes checklist, questions, time limit, pass mark, the availability note and "Start custom mock").

- [ ] **Step 1: Write the failing tests**
  - "papers show questions, time and pass mark": `paperLine` for 120, 45 and 90 minutes, and the row on screen.
  - "a paper sat before shows how it went last time".
  - "Make your own opens a sheet with the custom controls".
  - In `popups_test.dart`: the sheet closes by tapping outside, by the back gesture and by swiping.

- [ ] **Step 2: Run them to make sure they fail.** Step 3: Implement. Step 4: Run `flutter test` and
  `flutter analyze`.

- [ ] **Step 5: Commit** `feat: practice papers first on the Mock test tab`

---

### Task 13: Settings groups by shade

**Files:**
- Modify: `lib/core/widgets/area_box.dart` (add `ShadeBox`), `lib/modules/mcq/learn/mcq_settings_screen.dart`
- Test: `test/core/area_box_test.dart`, `test/modules/mcq/learn/progress_screen_test.dart` ("settings screen shows
  options")

**Interfaces:**
- Produces: `class ShadeBox extends StatelessWidget { const ShadeBox({super.key, this.title, required this.children}); }`.
  It's an `AreaBox` without an area: fill `c.midShade`, a 1 px `c.border` edge, `corners`, the same heading style,
  and the same padding.
- Settings wraps each group in a `ShadeBox`, with the heading as its title: Look and feel; Banks shown (with
  `BankSourceSettings`); Progress backup; and the last group.

- [ ] **Step 1: Write the failing tests**
  - "a shade box uses midShade and has a heading".
  - "settings groups sit in shaded boxes": `find.byType(ShadeBox)` finds 4.

- [ ] **Step 2: Run them to make sure they fail.** Step 3: Implement. Step 4: Run `flutter test` and
  `flutter analyze`.

- [ ] **Step 5: Commit** `feat: settings groups told apart by shade`

---

### Task 14: No bars anywhere, and the rules written down

**Files:**
- Delete:
  - `ProgressRing` and `ProgressBar` from `lib/modules/mcq/learn/widgets/panels.dart`, and their test in
    `test/modules/mcq/learn/panels_test.dart`;
  - `lib/modules/mcq/tags/topic_label.dart` and `test/modules/mcq/tags/topic_label_test.dart`, if nothing uses them
    any more.
- Modify: `lib/modules/mcq/author/publish_screens.dart` (three `FProgress()` → `FCircularProgress()`), `AGENTS.md`
- Create: `test/core/no_bars_test.dart`

**Interfaces:**
- `no_bars_test.dart`, in the style of `no_material_test.dart`: it fails if any `lib/**/*.dart` line matches
  `\b(ProgressBar|FProgress|LinearProgressIndicator)\(`.
- **AGENTS.md:**
  - In "Rules", replace "The Author area follows this; learner screens don't yet." with the colour-meanings table from
    the spec, and add: "Progress is always the answer ring (`AnswerRing`), never a bar: `test/core/no_bars_test.dart`
    enforces it."
  - In "Tags", say that places in the book are Part → chapter → section tags, and that Practise chooses one place at a
    time (`TagChoices.choosePlace`).

- [ ] **Step 1: Write `no_bars_test.dart` and run it.** Expected: FAIL, listing `publish_screens.dart` and `panels.dart`.

- [ ] **Step 2: Make the deletions and replacements, and update AGENTS.md**

- [ ] **Step 3: Run `flutter test` and `flutter analyze`**
Expected: all pass, no issues

- [ ] **Step 4: Commit** `refactor: no progress bars anywhere, and the colour rules in AGENTS.md`

---

### Task 15: Names for the 2382 bank's places (question-banks repo)

This is content, not app code. It's done in the owner's main checkout (for `reference-materials/`) against the Author
area's local copy of the question-banks repo (its folder is in Author → Settings → Publishing).

- [ ] **Step 1: List the places with questions.** Use a throwaway script (not committed) that loads the bank with
  `loadBanksRepo(DirectorySource(<repo>))` and prints `placeOfQuestion` for every question, grouped by Part, chapter
  and section with counts. Expected today: 7 Parts, 28 chapters, 83 sections.
- [ ] **Step 2: Draft a short title for each, in our own words.** Check each against the heading in
  `reference-materials/BS 7671.regs/<chapter>.md` (Part 7: `<section>.md`). Never copy a heading word for word, and
  never write from memory. Keep each one short enough for a row ("Protection against electric shock").
- [ ] **Step 3: Write them into `banks/bs7671-2382/bank.yaml` under `book:`** as Part → chapter → section entries
  (`id`, `title`; no `confused_with` yet).
- [ ] **Step 4: Validate**

Run: `cd packages/bank_format; dart run bank_format:validate <repo folder>`
Expected: `0 problem(s)`

- [ ] **Step 5: Hand over to the owner.** They check the titles in the Author area (Bank settings → Book outline)
  and publish from there. Claude doesn't publish.
