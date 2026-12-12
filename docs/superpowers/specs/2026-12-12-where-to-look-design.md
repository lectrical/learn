# Where to look: reading the question and finding the place in the book

## Why

The 2382 exam is open book, and the questions carry no labels: nothing says which section or regulation a
question is about. The owner's experience of the test: the first half runs in book order, following the
breakdown in the course PDF; about halfway, questions from Parts 4, 5, 6, 7 and 8 come mixed. Parts 4 and 5
are the hardest to find your way in, because they are large and cover the same subjects from two sides
(Chapter 43 and Section 533 both deal with overcurrent, Chapter 46 and Section 537 both with isolation).

So the app should train two skills, on real questions:

1. **Reading the question:** spotting the words that say what it is really about.
2. **Picking the place:** deciding which chapter and section to open, especially when two places look right.

Today a question's `reference` (e.g. "BS 7671 Reg 411.3.3") appears only after answering, and most hints
give the answer away rather than saying where to look.

## Goals

- Learners read a question for its key words, then pick the chapter and section, before answering.
- The wrong places offered are the ones people really confuse, so the drill trains the hard choices.
- After answering, learners see why the answer is in this place and not the tempting other one.
- A short in-app guide to how the book is laid out, each rule linked to practice on it.
- A mock test that runs like the real one: book order first, then Parts 4 to 8 mixed, no labels.
- Progress shows which overlaps a learner gets wrong.

## Non-goals

- Timing how fast learners find a page in a printed book (dropped: the plan is reading and placing).
- Rewriting existing hints (a later drafting job).
- Showing any text from the book. Only regulation numbers and our own short wording appear.

## Anti-goals

- Giving the answer away: everything here points to a place, never to a choice.
- Wrong places picked at random, which make the drill a guessing game and teach nothing about overlaps.
- Labels during a mock test.

## Approaches

- **A. Work the place out from the existing `reference`, and add a written `find` note per question (chosen).**
  Every question already names its regulation, so placing works on the whole bank at once. Key words and the
  "why here, not there" explanation need writing, so they appear only where written (Parts 4 and 5 first).
- B. Write the place and everything else by hand on every question. Better control, but nothing works until
  over 1,100 questions are written up.
- C. A separate bank of "where would you find…" questions. Simple, but it trains a list of facts, not reading
  real exam-style questions.

The owner chose A, and on 12 December 2026 approved this version ("do it"), which refocuses the first draft on
reading and placing.

## Design

### The book outline (`bank.yaml`, optional `book`)

Our own short titles for Parts, chapters and the sections that matter, plus the places that get confused:

```yaml
book:
  - id: "4"
    title: Protection for safety
    children:
      - id: "43"
        title: Protection against overcurrent
        children:
          - id: "433"
            title: Protection against overload
            confused_with: ["533", "523"]
  - id: "5"
    title: Selection and erection of equipment
    ...
```

- `confused_with` lists places (ids anywhere in the outline) that a learner might pick instead. It works both
  ways: listing 533 under 433 also makes 433 a confusion of 533.
- Without `book`, everything still works with numbers only, and wrong places come from the same Part.
- The first list of overlaps for the 2382 bank is Claude's call, to be checked by the owner and drafted
  against the checked text: 41 with 531 and 54 (automatic disconnection and RCDs, earthing); 411.3.1.2 with
  544 (bonding); 43 / 433 / 434 with 533 and 523 (overcurrent, cable ratings); 44 / 443 with 534 (surge);
  42 / 421 / 422 with 527 and 532 (fire, AFDDs); 46 with 537 (isolation and switching); Part 7 sections
  with the general rule they change (701 with 411.3.3, for example).

### Where a question sits (`placeOf`, in `bank_format`)

A pure function reads the first regulation, section, chapter or table number in a `reference` and gives its
Part, chapter and section: `411.3.3` gives 4, 41, 411; `Table 41.1` gives 4, 41; `Section 537` gives 5, 53,
537; `Chapter 46` gives 4, 46. Part 7 has sections but no chapters, so there the section stands in as the
chapter: `701.411.3.3` gives 7, 701, and no section step. References it can't read (appendices,
Part 2 definitions, other documents) give null; those questions skip the placing steps. About 97% of current
references read cleanly. A question may also give `find.place` to set its place by hand.

### The `find` note on a question (optional)

```yaml
find:
  keys: [mobile equipment, outdoors]
  why: Mobile equipment used outdoors needs extra protection, and Chapter 41 says when that is required.
  not_here: "531"
  not_here_why: Section 531 is about choosing and fitting the RCD; this asks when one is needed.
  index: Socket-outlets        # optional: the book's index entry that leads here
```

- `keys`: words or phrases from the question. The validator checks each appears in the question text.
- `why`: why the answer is in this place, in our own words.
- `not_here` and `not_here_why`: the tempting wrong place and why it isn't that. `not_here` must be a place the
  validator can read.
- `index`: an index word that leads to the place, as a backup route. A reference-books tool checks it against
  the book's printed index (which is in the checked pages) so it never sends anyone to the wrong place.
- The parser reads named keys only, so older phone apps ignore `find` and `book` (a test pins this). The
  writer writes both; the Author area edits both.

### Practise: reading and placing before answering

A practice option, **Where would you look?**: Off, **Chapter**, or **Chapter and section**. Off by default,
remembered like the other practice options. Mock tests never use it.

When on, each question with a place goes through these steps before its answers appear:

1. **Key words** (only where the question has `find.keys`): the question text, with each word tappable to
   mark it. **Check** shows the author's key words marked, each with nothing more than its highlight, then
   **Next**. Not scored: it is practice in reading.
2. **Chapter:** four choices, each the number and our title. The right chapter, its `confused_with` chapters
   first, then others from the same Part, then the neighbouring Part. Right or wrong is shown with the right
   place, then the learner goes on.
3. **Section** (Chapter and section only, and only where the place has a section): the same, from the
   sections of the right chapter plus any confused sections elsewhere (433 offers 533).
4. The answers, scored as now. Place picks are recorded apart and never change the score.

Wrong places are only places some question in the bank points to, or that appear in `book`. The choices are
kept in the session, so pausing and resuming shows the same ones.

### After answering: "How to find it"

The feedback panel shows, under the reference and before the explanation, where the question has `find`:

> **How to find it**
> Key words: *mobile equipment*, *outdoors*
> Why Chapter 41: …
> Not Section 531: …
> In the index: Socket-outlets

In hint blue with a map icon, so colour isn't the only clue. Without `find`, the panel shows the place worked
out from the reference ("Part 4 › Chapter 41 › 411") so every question still teaches where it lives.

### The step-by-step hint (drill off)

With the drill off, the hint button becomes **Where to look** for questions with a place. Each tap shows one
more step: the Part, then the chapter, then the section, then the author's `hint`. "Hint used" is recorded
from the first tap, and the number of steps is kept too.

### "How the book is laid out" guide

A screen reached from the bank's home, from a bank-level `guide` list written by the author:

```yaml
guide:
  - title: Part 4 or Part 5?
    text: Part 4 says what protection must be achieved. Part 5 says how to choose and install the equipment
      that achieves it. If the question is about a device's type, rating or fixing, start in Part 5.
    places: ["4", "5"]
```

Each rule has **Practise these**, which starts a practice session with the drill on, on questions whose place
is in `places`. Claude drafts the rules for the 2382 bank (Parts 4, 5, 6, 7, 8, appendices; check Part 7 first
when a location is named), for the owner to check.

### Book places as tags

Chapters and sections become a new kind of tag (a `TagSource` in `tag.dart`), so the Practise screen can
pick questions by place ("Chapter 43", "Section 533") like any other tag. The guide's **Practise these** uses
them.

### A mock test like the real one

A test template may say `order: exam` and `mix_from: <section id>`. Questions are picked by section counts as
now; questions from sections before `mix_from` are placed in book order, and from `mix_from` onwards they are
shuffled together. For the 2382 bank: `mix_from: lo4`, so Parts 1 to 3 come in order and Parts 4 to 8 mixed.
Nothing during the test names a section.

### Progress

- **Finding your way** box on the Progress screen: for each overlap (a place and the places confused with it)
  that the learner has met in the drill, how often they picked right, weakest first ("43 or 533: right 4 of
  10"). Below it, chapters by placing score.
- A **Hard to find** stats tag (one rule in `statsRules`, with a test): questions whose place the learner
  picked wrongly last time.
- Every figure comes from `AnswerLog`.

### Storage

`SessionItems` gains `keysChecked` (bool), `chapterChoice`, `sectionChoice` (text, nullable)
and `hintSteps` (int, default 0); right or wrong is worked out from the snapshot. Drift migration with a
test. The snapshot gains the place, the choices offered and `find`, so past results never change when a bank
is updated.

### Author area (Windows)

- Question editor: a **How to find it** group (key words, why, not here, why not, index word) and the place
  worked out from the reference, or "Can't read this reference".
- Bank settings: **Book outline** (titles and confused places) and **Guide** editors.
- Coverage: how many questions in each chapter have a `find` note.

### Writing the content (after the code)

- Claude drafts, in our own words and marked `claude-draft` for the owner to check: the `book` outline and
  overlaps, the `guide` rules, and `find` notes for Parts 4 and 5 first, in batches like the question drafts.
- The brief for `find`: key words come from the question; `why` names the place and the reason; `not_here` is
  the place a learner would most likely open instead; never hint at which answer is right; check against the
  checked text, never memory.

## Constraints

- forui widgets, `AppPage`/`AppCard`, theme colours, 4 px corners, UK English.
- New learner screens pass `accessibility_test.dart` in every theme (48×48 targets, labels, contrast); the
  guide sheet closes by tap outside, back and swipe.
- Test first for every piece: `placeOf`, choice picking, parser, writer and validator, migration, the exam
  order, the stats rule, the screens.
- Banks `main` is what phones read: the new bank fields go there only after an app that reads them is
  released.
- Nothing from `reference-materials/` is committed.

## Left to the builder

- Exact layout of the key-word step and the Progress box, within the rules above.
- How many sections to offer when a chapter has fewer than four (fill from confused places, then the
  neighbouring chapter).
