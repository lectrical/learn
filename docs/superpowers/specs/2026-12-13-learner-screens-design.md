# Learner screens: one ring, meaningful colour, and narrowing down by the book

## Why

The learner screens have drifted apart, and the practise flow doesn't make sense:

- Progress is drawn three ways, each measuring something different. The bank list has a ring ("answered right at
  least once"), the bank page has bars ("% correct", green above 60%, red below), and Practise has dots that fill a
  quarter, a half or all the way (weak, getting there, strong). The question screen, results and Progress use bars too.
- The bank page's Practise and Mock test buttons sit side by side with Practise filled, so they read as tabs with
  Practise selected. The learning-outcome sections under them look like Practise's contents, but tapping Practise
  again opens a different screen, and tapping a section opens Practise with a "Section: …" strip you can only remove.
- Colour doesn't mean one thing. Amber means "flag" but also "getting there". Red means "wrong" but also "low time".
  The 2382 bank's own colour is blue, which means "hint".
- Several screens are walls of information (Progress above all).

The owner wants the whole app to feel intuitive at first glance. Progress is always the same ring, every colour means
one thing, and every screen shows only what fits what the learner has chosen so far. Practise is where this shows most.
Narrowing down starts from the book (Part → chapter → section), then topic, then the learner's own stats, and is part
of the tag system rather than a separate filter.

## Goals

1. **One ring** for progress everywhere. No progress bars anywhere in the app, and no filling dots.
2. **The Practise tab** narrows down on one page, with steps that fold away. It starts with BS 7671 Part, chapter and
   section, then topic, then Your stats. Each step lists only what fits the choices made so far.
3. **Real tabs** on a bank's page: Practise | Mock test.
4. **One meaning per colour** on every learner screen, and less on each screen: Home, Question, Results, Review,
   Progress, Mock test tab, Settings.
5. **Names** for the 2382 bank's Parts, chapters and sections (its book outline), so places don't show as bare numbers.

## Non-goals

- How questions are picked and weighted (`engine/selection.dart`, topic `weight`, section `share`) doesn't change.
- Mock tests stay built on the exam's learning outcomes (`tests.yaml` and the custom mock checklist).
- The Author area's layout doesn't change, except that its linear busy bar becomes the circular one (goal 1).
- No new themes and no palette changes.
- Questions that have no place in the book aren't given one here. Today that's 11 of the 705 in the 2382 bank, mostly
  definitions and appendices.

## Anti-goals: failure even if it technically works

- A screen showing anything unrelated to the current choice: pick Part 4 and nothing from another Part appears.
- A step on screen that can't narrow anything.
- A colour that means two different things, or a colour that is the only clue.
- A choice that leaves the learner with no questions (the tag rule already in `TagChoices`).
- Walls of text or figures.

## Constraints

- forui widgets, `AppPage`, `AppCard`, `AreaBox` and the shared widgets in `lib/core/widgets/`. No Material widgets.
- Colours from the palette only. Corners from `corners` / `cornerRadius`, but rings and dots stay circles.
- Every learner screen passes `test/core/accessibility_test.dart` in every theme, light and dark (48×48 targets, labels,
  4.5:1 text contrast). Popups close by tap outside, back gesture and swipe.
- Every figure about past answers comes from `AnswerLog`. A single session's own score keeps coming from that
  session's items, as today.
- Write a failing test first. Use UK English everywhere.
- Plain, readable code the owner maintains. Drift is the only code generation.

## Approaches considered (for the Practise tab)

1. **BS 7671 places as an ordinary tag group (chosen).** `TagGroup.book` becomes the "Where in the book" step, with
   Parts added above chapters and sections. The page draws one folding box per group from the same `TagChoices`, so
   counts, hidden rows and the never-empty rule carry over unchanged. Picking a topic first shrinks the Parts for free.
2. *Places as a separate filter* that limits the tags, like today's learning-outcome limit. This is simpler on its own,
   but picking a topic wouldn't shrink the Parts without extra code, and it keeps narrowing split from the tag
   system, which is the split the owner wants gone.
3. *A general step builder*, where every tag kind declares its own box. This is too much machinery for three or four
   boxes, against the plain-code rule.

The owner described the experience and left the how to Claude, so approach 1 is Claude's call. Layout A (one page,
steps fold away) and ring 3 (right, wrong, not tried) were the owner's picks from mockups. Layout B (one list at a
time) and C (guided steps) were rejected, as were rings showing "how you're doing lately" (it uses amber, and hides
how much is left) and "how much you know" (one colour, so mostly-wrong looks like not-yet-tried).

## The ring

One widget everywhere (suggested: `AnswerRing` in `lib/modules/mcq/learn/widgets/`). It replaces `ProgressRing`,
`ProgressBar` and `LabelDot`, which are deleted.

- **For a set of questions:** a green arc for questions whose **latest** answer was right, then a red arc for those
  whose latest answer was wrong, then empty track for those never answered. Red is drawn thinner than green, so the
  two differ in shape as well as colour.
- **The number in the middle** is always the % of the set's questions whose latest answer was right, rounded down so
  it never flatters. It shows "–" when none have been answered. A number inside a ring never means anything else.
- **Sizes:** about 34 px in rows, 56 px on bank cards and the Progress bank card, 96 px on Results, and about 26 px
  with **no number** beside "5 of 20" on the question and review screens.
- **Words for screen readers:** "18% right: 130 right, 50 wrong, 525 not tried".
- **The figures** come from a new `AnswerLog` method giving right, wrong and not tried for a set of question ids.
  Only questions still in the bank count.
- **During a session**, the small ring counts that session's items: green right, red wrong, empty not yet answered.
  In a **mock test** right and wrong stay hidden until the end, so answered questions fill in `primary` (violet) and
  the rest stay empty.
- **The bank card** says it once in words under the title: "130 right · 50 wrong · 525 not tried".
- **The Author area's** linear `FProgress` busy bars become `FCircularProgress`, so nothing in the app is a bar.

## Colour meanings (learner screens)

| Colour | Means |
|---|---|
| Green | right (answers, rings, Pass) |
| Red | wrong (answers, rings, Fail) |
| Amber | flags and warnings: mock flags, bookmarks, low time |
| Blue | hints |
| `primary` (violet in Aura) | what's chosen, ticks, buttons, the selected tab, answered-but-unmarked in a mock |
| Area **slate** | places in the book: Where in the book, Finding your way, Where you went wrong |
| Area **coral** | topics (and skills, when a bank has them) |
| Area **pink** | you: Your stats, your tests (mock tests on Progress, practice papers) |

- `Area.violet` isn't used on learner screens, because it matches `primary` in Aura.
- Groups with none of these meanings (Settings) are told apart by shade (`deepShade`, `midShade`, `background`), not
  by an area colour.
- Neighbouring boxes never share a colour, and colour is never the only clue: every box has a heading, and every ring
  has a number or words.
- Bank colours (`bank.yaml` `colour`) no longer appear on bank cards, because a bank's colour can clash with these
  meanings (the 2382 bank is blue). The small dot in Settings → Banks shown stays, next to the bank's name.

## Places as tags

`BookTags` (`lib/modules/mcq/tags/book_tags.dart`) changes from chapters → sections to **Parts → chapters → sections**:

- **Part tags** (`book-4`, title from the outline, e.g. "Part 4 · Protection for safety") hold every question placed
  anywhere in that Part, **including** questions placed only at Part or chapter level, with no section.
- **Chapters** and **sections** sit inside, as today.
- In **Part 7** there are no chapters: its sections (701, 704…) are the second level, as `placeFromId` already treats
  them.
- Labels come from `placeLabel`, so they read "Chapter 41" until the outline gives names (goal 5).

**Choosing a place is one path, not ticks.** The book group holds at most one chosen place. Choosing one replaces the
last, and the questions it gives are **that tag's own `questionIds`**, so a chapter's questions with no section aren't
lost. (Today's `_smallest` rule would drop them, because it ticks only the smallest rows.) Clearing the place clears
the group. Topics and stats keep adding together within their group, as now. Every count, the hidden-rows rule and the
never-empty rule (`_withoutEmpty`) work across all groups, including the place. How `TagChoices` represents the one
chosen place is left to the builder.

The learning-outcome **limit** (`TagChoices(limit:)`, `withoutLimit`, the `sections` link parameter, the "Section: …"
strip) is removed from Practise. Learning outcomes remain for mock tests and question weighting only.

## A bank's page: Practise | Mock test tabs

- `/mcq/bank/:bankId` opens the bank's page: the bank's title, then real tabs (forui `FTabs`), **Practise** open by
  default.
- `/mcq/bank/:bankId/practice` and `/mcq/bank/:bankId/mock` open the same page on that tab, so existing links and the
  `filter` parameter still work.
- Practise takes a new `place` parameter (`?place=41`), which opens with that place chosen.
- `bank_screen.dart`'s list of learning outcomes, bars and play buttons is removed.

## The Practise tab (layout A)

One page with at most **one box open** at a time. Tapping a folded box opens it and folds the open one. Choosing a
place folds the Where box and opens the next box that can still narrow. Ticking topics or stats doesn't fold their box
(several can be ticked), so it folds when another box is opened. A folded box with nothing chosen is one line with its
heading, "Any" and ›.

**Every row's count and ring** are for exactly the questions that row would give under the other choices. With RCD
protection ticked, the Part 4 row reads 4 and its ring covers those 4.

1. **Where in the book** (slate box).
   - At the start it's open and lists the Parts that have questions. Each row shows a ring, "Part 4" with the name
     under it, and the count. Tapping a row chooses it.
   - Once a place is chosen, the box folds to one line: ring, "Part 4 · Protection for safety", ✕, and under it
     "Narrow to a chapter ›" (or "Narrow to a section ›"). That last link shows only when the place has two or more
     children with questions.
   - "Narrow to…" opens the box on the chosen place's children only, and choosing one makes the folded line read
     "Part 4 › Chapter 41".
   - ✕ clears the place. Each step of the folded path is tappable: in "Part 4 › Chapter 41", tapping "Part 4" goes
     back to all of Part 4.
   - A small "How the book is laid out" icon button sits in the box's heading when the bank has a `guide`, and opens
     the guide screen.
   - A bank with no places (no references in the book) has no Where box at all.
2. **Topic** (coral box).
   - Lists only topics with questions under the other choices. Each count and ring is for exactly the questions that
     row would give (so "RCD protection · 4" under Part 4).
   - Rows have tick boxes and several can be ticked. The folded line names what's ticked ("RCD protection" or "RCD
     protection, Overcurrent protection"), with ✕.
   - Big topics with smaller ones inside keep today's open and tick-all behaviour.
   - **The box is hidden when it can't narrow anything** (fewer than two topics with questions under the other
     choices), unless something in it is ticked, so it can be unticked.
   - If the bank has skills or difficulty, they appear in the same coral box as a second folded line, "Skill", with
     the same rule.
   - A bank with no topics keeps today's fallback (its sections as topics).
3. **Your stats** (pink box).
   - Folded until tapped. Lists only stats rows with questions under the other choices, with counts and **no ring**,
     since a ring on "Wrong last time" would only ever be red.
   - Before any answers it says "Answer some questions and the app will start to spot patterns here."
4. **Footer** (always in view).
   - The choices as small removable chips ("Part 4 ✕", "RCD protection ✕").
   - The options line as today (how many, timer, order, "Where would you look?").
   - The button "Practise N questions", disabled at 0.
   - The "n of N questions" note stays when the count setting limits it.

**Order of steps.** Where comes first, but the learner can start anywhere. Tapping the folded Topic line first and
ticking RCD protection makes the Where box list only Parts 4, 5 and 6, with RCD counts.

**The session's title** is what was chosen ("Part 4 › RCD protection"), or the bank's title when nothing was. That's
what the Resume card and History show.

**What opens first.** With no `place` or `filter` link, Where is open. With `?place=`, Where is folded on that place
and the next box that can narrow is open. With `?filter=wrong`, Your stats is open with "Wrong last time" ticked. If
that finds nothing, it shows "Nothing wrong last time." as today.

## Home

- Kept: the Resume cards (small ring, no number: "Resume practice · Question 5 of 20 · Part 4 › RCD protection"), the
  "Question banks" heading, and the bank cards.
- **Bank card:** the title, the words line ("130 right · 50 wrong · 525 not tried", or "Not started · 40 questions"),
  and a 56 px ring. No colour stripe. Tapping it opens the bank's page on Practise.
- **Removed:** the Practise, Mock test and Review mistakes buttons, and the "Which bank?" sheet. Review mistakes now
  lives in Your stats as "Wrong last time".
- The bottom list becomes just **Progress** and **Settings**. History moves into Progress.

## Question screen (practice and mock)

- The header reads: back, a small ring (no number), "5 of 20", then the actions as today (bookmark, pause, report or
  Submit). The 4 px bar under the timer is removed.
- **Timer strip:** neutral (`selected`) normally, and an **amber** wash with amber text and icon when under 5 minutes
  (today it's red).
- Everything else stays the same: question, answers with their right and wrong colours, hint (blue), feedback,
  Previous and Next, and the mock flag (amber) and grid.

## Results

- A 96 px ring for the session (from its items: green right, red wrong, empty not answered), with the % in the middle.
  Under it, "43 right · 17 wrong". For a mock, a Pass or Fail chip ("✓ Pass · needed 60%"). "Time's up" stays as a
  status box, now **amber** rather than red.
- **Where you went wrong** (slate box): only places with at least one wrong (or unanswered) question in this session,
  worst first (most wrong first, then lowest % right). A place is the chapter, or the section in Part 7. Each row has the session's ring for that place, its
  name and "6 wrong", and opens Review at that place's first wrong question. It shows three rows, then "N more
  places ›". Questions with no place go under a last row, "Elsewhere". The box is hidden when nothing was wrong.
- **Buttons:** "Review answers", and "Practise the 17", which starts practice on just the wrong and unanswered
  questions (as `practiseQuestions` does for the guide). The second button is hidden when nothing was wrong.
- Time taken and hints used move to the top of Review.
- `QuestionFeedback` (grouped by learning outcome) is replaced by the box above.

## Review

- Its bar becomes the small ring beside "5 of 20", like the question screen (here, all marked).
- Time taken and hints used show once at the top.

## Progress

- The bank picker pills when there's more than one bank, as today.
- **Bank card:** a 56 px ring, the title and the words line.
- **Where in the book** (slate box): the Parts as rings, names and counts, the same rows as Practise. Tapping a Part
  shows its chapters in the box (with a way back to the Parts). Tapping a chapter opens Practise with `?place=` that
  chapter.
- **Mock tests** (pink box): the existing chart with its pass-mark line, then "All N tests ›", which opens the existing
  History screen.
- **Finding your way:** the existing content, folded behind a slate line until tapped, and hidden until there are picks
  (as today).
- **Removed:** Weakest sections, By section and its bars, and the long history list. `StatsRepository` and `BankStats`
  go once nothing uses them. Their figures now come from `AnswerLog`.

## Mock test tab

- **Practice papers** (pink box): each paper from `tests.yaml` as a row with its title, "60 questions · 2 h · pass
  60%", "Last time: 72% · passed" when sat before, and a Start button. Sessions store their title, not the paper, so
  "last time" matches finished mock sessions of this bank with the same title (the builder may store the paper id
  instead, if that's cleaner).
- **Make your own:** a plain folded row that opens a bottom sheet holding today's custom mock controls (learning
  outcomes checklist, questions, time limit, pass mark, Start).

## Settings

The same contents, with each group in its own box told apart by shade, not by an area colour.

## Rules to write down and enforce

- **AGENTS.md:** learner screens now follow the colour rules, with the colour-meanings table above. Progress is
  always the answer ring, never a bar. Remove "learner screens don't yet".
- **A test** that fails if a bar comes back: `ProgressBar`, `FProgress` or `LinearProgressIndicator` anywhere in
  `lib/` (in the style of `no_material_test.dart`).
- **Tests** for the ring's figures and words, the Part → chapter → section tags (including chapter-only questions), the
  one-place choice, the Topic box hiding when it can't narrow, the folding order, the `place` link, and Results' places
  worst first.
- **The new bank page and both tabs** are listed in `accessibility_test.dart`. The Make your own sheet passes
  `popups_test.dart`.

## Names for Parts, chapters and sections (the 2382 bank's book outline)

The book outline (`bank.yaml` `book`, edited in the Author area under Bank settings → Book outline) is empty in the
published 2382 bank. Until it's filled, every place reads as a bare number. This is the content step already planned
in `2026-12-12-where-to-look-design.md` ("Writing the content"), moved ahead of the rest of that content:

- Titles for the **7 Parts, 28 chapters and 83 sections** that have questions today, in **our own short words**,
  checked against `reference-materials/` (never memory), and never copied headings.
- Claude drafts them for the owner to check before publishing, like question drafts. `confused_with` and the `guide`
  stay with the rest of the where-to-look content.
- This lives in the question-banks repo, not this app. The app needs no change for it: `placeLabel` already uses the
  titles.

## Left to the builder

- How `TagChoices` holds the one chosen place, and whether `PracticeData.labels` and `TopicLabel` / `scoreOf` are
  deleted (they will be unused once the ring replaces the dots).
- Exact ring stroke widths, tab styling within forui, and fold animations, if any.
- Whether the mock tab matches "last time" by title or stores the paper id.
- The order of work, as long as each step leaves the app working and tested.

## Calls Claude made (for the owner to check)

- Home loses its Practise, Mock test and Review mistakes buttons, and History moves under Progress.
- Bank colour stripes go from bank cards (the dot stays in Settings).
- The number in a ring always means % right, and session rings carry no number.
- Low time and "Time's up" become amber, not red.
- Your stats rows have no rings.
- Skills, when a bank has them, share the coral Topic box.
- Settings groups use shade, not area colour, and `Area.violet` isn't used on learner screens.
- Results' "Where you went wrong" works at chapter level (sections in Part 7).
- On Progress, tapping a chapter opens Practise on it rather than drilling to its sections.
- Topic and stats boxes stay open while ticking. The folded place path is tappable to step back.
- A practice session is titled by what was chosen ("Part 4 › RCD protection").
