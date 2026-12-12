# Where to look: teaching book use

## Why

The 2382 exam is open book. Learners lose marks less from not knowing than from not finding: a vague
question ("Which of these is permitted…") gives no clue which part of BS 7671 to open. Parts 4 and 5 are
most of the bank (about 610 of 1,100 questions) and suffer most. The app should train two skills:

1. reading a question for the words that say what it is really about, and
2. going from those words to the right Part, chapter and regulation quickly.

Today the reference (`reference`, e.g. "BS 7671 Reg 411.3.3") is shown only after answering, and hints
are mixed: most give the answer away rather than say where to look.

## Goals

- A **"Where would you look?" drill** in Practise: pick the chapter (or section) before seeing the answers.
- A **step-by-step "Where to look" hint** in practice: Part, then chapter, then regulation, then the
  author's hint.
- A **"How to find it"** note after answering: the key words in the question and the route to the answer.
- A per-chapter **book-use score** on the Progress screen.

## Non-goals

- Rewriting existing hints (a later drafting job).
- Showing any text from the book. Only regulation numbers and our own short titles appear.
- Changing mock tests: they stay exam-like, with no drill and no hints.

## Anti-goals

- A drill whose right answer is a coin toss (choices must be real alternatives a learner might confuse).
- Hints or notes that give the answer away: they point to a place, never to a choice.

## Approach

Considered:

- **A. Drill and ladder worked out from the existing `reference`, plus an optional `lookup` field (chosen).**
  Every question already names its regulation, so the drill and hint ladder work on the whole bank at once,
  without new writing. "How to find it" needs writing, so it appears only where it has been written.
- B. A new hand-written `lookup` route on every question, driving everything. Better wording, but nothing
  works until 1,100 questions are written up.
- C. A separate "book navigation" bank of questions like "Where are the bathroom rules?". Easy to build,
  but it trains a list of facts, not reading real questions.

The owner chose A ("Run with it", 12 December 2026).

## Design

### Bank format (`packages/bank_format`)

- **`book` in `bank.yaml` (optional):** the book's outline in our own short words, two levels:

  ```yaml
  book:
    - id: "4"
      title: Protection for safety
      children:
        - id: "41"
          title: Protection against electric shock
        - id: "43"
          title: Protection against overcurrent
  ```

  Ids are Part numbers ("4") and chapter numbers ("41"). Sections ("411") need no titles. Without `book`, the
  drill and ladder show numbers only.
- **`lookup` on a question (optional, plain text):** "How to find it". Suggested shape, not enforced:
  `Key words: mobile equipment, outdoors. These mean additional protection: Chapter 41, Reg 411.3.3.`
- **`placeOf(reference)`**, a pure function: reads the first regulation, section, chapter or table number
  in a reference and returns its Part, chapter and section (`411.3.3` → 4, 41, 411; `Table 41.1` → 4, 41;
  `Section 537` → 5, 53, 537; `Chapter 46` → 4, 46). Appendices, Part 2 definitions and anything it can't read
  give null, and such questions are left out of the drill and get only the author's hint. About 97% of
  current references read cleanly.
- The parser reads named keys only, so older phone apps ignore the new fields (a test pins this). The
  validator checks `book` ids are unique and `lookup` is a string; the writer writes both.

### Practise: the drill

- A new switch in the practice options popup: **Where would you look?** Off, **Chapter**, **Section**.
- When it is on, each question opens with the question text and four choices of place in place of the answers:
  - Chapter level: the right chapter and three others, preferring the same Part (41 → 42, 43, 44), and
    filling from the neighbouring Part when the Part has too few. Titles from `book` beside the numbers.
  - Section level: the right section and three others from the same chapter (411 → 412, 413, 415),
    falling back to Chapter level when the chapter has too few.
- Picking one shows right or wrong (with the correct place), then the normal answers appear. The answer is
  scored as now; the place pick is recorded apart and never changes the score.
- Questions whose reference can't be read skip straight to the answers.
- The list of chapters and sections to choose from is every place that some question in the bank points to
  (and the chapters in `book`), so a choice is never a place the bank knows nothing about. *(Claude's call.)*
- The drill is off by default and remembered like the other practice options. *(Claude's call.)*
- With the drill on, the step-by-step hint starts after the place pick, at the regulation step, since the
  learner has just been shown the Part and chapter. *(Claude's call.)*

### Practice: the step-by-step hint

- The hint button becomes **Where to look** where the question has a place. Each tap shows one more step:
  1. Part 4 · Protection for safety
  2. Chapter 41 · Protection against electric shock
  3. Reg 411.3.3 (the reference as written)
  4. the author's `hint`, if any
- "Hint used" is recorded from the first tap, as now, and the number of steps taken is kept too.
- Questions with no place keep today's single hint.

### After answering: "How to find it"

- Where a question has `lookup`, the feedback panel shows it under the reference, headed **How to find it**,
  before the explanation. In hint blue, with an icon, so colour isn't the only clue.

### Progress: book-use score

- A **Finding it in the book** box: for each chapter with drill answers, how often the learner picked the
  right place, weakest first. Figures come from `AnswerLog`, like every other figure about past answers.
- A stats tag, **Hard to find**: questions whose place the learner picked wrongly last time (one rule in
  `statsRules`, with a test), so they can practise just those.

### Storage

- `SessionItems` gains `placeChoice` (text, nullable), `placeCorrect` (bool, nullable) and `hintSteps`
  (int, default 0). Drift migration with a test. The snapshot gains `lookup` and the place, so past results
  never change when a bank is updated.

### Author area (Windows)

- The question editor gets a **How to find it** field beside the hint, and shows the place worked out from
  the reference ("Part 4 › Chapter 41 › 411"), or "Can't read this reference" so the author can fix it.
- Bank settings get a **Book outline** editor for `book` (Part and chapter titles).

### Writing the `lookup` notes (after the code)

- Claude drafts `lookup` for Parts 4 and 5 in batches, like the question drafts: our own words, never book
  text, each question then carrying `claude-draft` for the owner to check. The brief adds: name the words in
  the question that point to the place, then the route; never hint at which answer is right.
- The `book` outline for the 2382 bank is written once, in our own short titles.

## Constraints

- forui widgets, `AppPage`/`AppCard`, theme colours, 4 px corners, UK English.
- New learner widgets pass `accessibility_test.dart` in every theme (48×48 targets, labels, contrast).
- Test first for every piece: `placeOf`, choice picking, parser/writer/validator, migration, stats rule, screens.
- Banks `main` is what phones read: the 2382 bank's `book` and `lookup` go there only after the app that
  reads them is released.

## Left to the builder

- Exact wording and layout of the drill choices and the Progress box, within the rules above.
- How the drill choices are kept stable when a session is paused and resumed (store them in the snapshot).
