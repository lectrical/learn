# Tags and stats: design

Status: approved by the owner on 2026-12-03.

Mockups the owner approved (git-ignored, on the owner's PC only):
`.superpowers/brainstorm/2013-1796334060/content/open-in-place-3.html` (version 2, three tabs)
and `stats-1.html`. Where a mockup and this document differ, this document wins.

Things marked **(my call)** were filled in by Claude. The owner can change any of them.

## Why

Today the practice screen shows every tag at once: 123 tags for 60 questions. 60 of them are
paper numbers, most of the rest are used once, and many choices find no questions.
The stats page shows little about what to study next.

The owner wants:

- tags that are useful and easy to understand, with broad ideas and smaller ones inside them
- to start with broad topics and refine, not see every tag at once
- two kinds of tag: fixed ones (topics and so on) and ones worked out from the learner's answers
- stats that clearly show strengths, weaknesses, common mistakes, patterns, and daily and weekly progress

## Goals

1. A learner finds the questions they want in a few taps and never lands on zero questions.
2. The stats page says, at a glance, what to practise next.
3. Every weakness the app finds has a button that practises it.
4. Adding a new stats tag or pattern means writing one small rule and adding it to a list.

## Not doing

- No streaks, points or badges.
- No syncing between devices.
- No tags that learners make up themselves.
- No spaced-repetition schedule.
- No change to how mock tests pick or mark questions.

It has failed if: the practice screen feels like a wall of choices again, stats make claims from
too few answers, or a fix to a question leaves wrong stats behind.

## Limits

- All rules in `AGENTS.md` apply (forui, palette colours, 4 px corners, accessibility test, tests first).
- Works on Android and Windows, offline. All stats are worked out on the device.
- Old app versions must still open new banks. They ignore fields they don't know, so adding fields is safe.
- Old progress and old backups must still load.

## Approaches

**A. One parent tag, with a child for each kind (chosen).** A tag has an id, a title and the
questions it covers. One child type reads topics and skills from the bank. Another applies a rule to
the learner's answers. The practice screen treats them the same.
Cost: stats tags are worked out each time, so it has to be quick.

**B. Save stats tags in the database.** Quick to read, but saved tags go stale when a question or a
rule changes.

**C. Two separate systems.** Simple to start, but combining them (Formulas *and* Often wrong)
means writing everything twice.

The owner suggested "a parent tag function with child modules for tag types". That is A.
Claude recommended it and the owner carried on with it.

## Two stages

1. **Tags:** bank format, Author area, saving extra answer details, the tag system, the practice screen, sorting the 60 questions.
2. **Stats:** the three-tab stats page and patterns.

Each stage gets its own plan and can be released alone. Stage 1 saves the new answer details
first, so stage 2 has data to show. Stage 1 keeps the present Progress page's layout, but its figures come from the new answer log (below).

---

# Stage 1: Tags

## What's in a bank

`bank.yaml` gets two optional lists. Topics have at most two levels. Skills have one level.

```yaml
topics:
  - id: earthing-and-bonding
    title: Earthing and bonding
    children:
      - id: bonding
        title: Bonding
skills:
  - id: tables
    title: Tables
```

Each question's `tags:` may only hold ids from those lists. A new `labels:` list is for the author's
own notes (`paper-q16`, `check`). Learners never see labels.

```yaml
tags: [bonding, tables]
labels: [paper-q16]
```

Validator rules:

- Ids are lowercase-kebab and unique across topics and skills together.
- Titles are not empty.
- A topic that has smaller topics can't be put on a question. Use one of the smaller ones.
- If a bank has `topics` or `skills`, every tag on a question must be in those lists. The message names the tag.
- If a bank has neither, tags are not checked, so older banks stay valid.
- Anything else about `labels` is free.

A question can have several topics and several skills, or none. A question with no topic appears under
an automatic topic, **Other**, placed last **(my call)**.

A bank with no topics uses its sections as the Topics tab **(my call)**: a section with children opens
in place like a topic. Questions that sit directly in a section with children appear as a first row
inside it named "General". The Skills tab is hidden when a bank has no skills and no difficulty set.

**Roll-out order:** publish the app repo first (the bank repo's check installs the validator from it),
then the bank repo's schemas, `AGENTS.md` and questions. Update `assets/starter_banks.zip` if
the sample bank changes. The sample bank itself needs no topics **(my call)**.

## Author area (Windows)

- **Bank settings** get a "Topics and skills" part: add, rename, reorder, delete. The id is made from the title when it is
  added and never changes after.
- Deleting one that questions use shows how many, and on confirming takes it off those questions.
  Deleting a topic with smaller topics deletes those too.
- Giving a first smaller topic to a topic that questions already use: those questions move to that smaller topic **(my call)**.
- **Question editor:** the tags box becomes two pick lists (Topics, Skills) and a Labels box with commas.
- **Question list:** "Add a tag" picks from the lists. Search finds topic titles, skill titles and labels.
- **CSV import:** `tags` must match ids in the lists (an unknown one is shown as a problem for that row). A new optional `labels` column.
- A bank with no lists keeps the present comma box for tags.
- Adding the first topic or skill to a bank whose questions already have tags: the app says how many tags there are and,
  on confirming, turns all of them into labels, so nothing is lost and the bank stays valid. Cancel adds nothing **(my call)**.

## Extra answer details to save

The progress database goes from version 1 to 2. Two new columns on `SessionItems` and one on `Sessions`, all empty for old rows:

| Column | Holds |
|---|---|
| `answeredAt` | When the question was answered (the latest change, in a mock) |
| `firstChosenIndex` | The first answer picked. In a mock, compare it with `chosenIndex` to see a change. |
| `endedEarly` (on `Sessions`) | Yes when the learner ended a practice session by starting another. Empty means no. |

For an old answer with no `answeredAt`, use the session's finish time, or its start time if it has none.
Version 1 backups still import, with all three left empty.

## The answer log

One place reads the saved answers for a bank. Every figure in the app uses it from stage 1: the home card, the bank screen,
the Progress page and everything in this design. It takes over from `StatsRepository`'s own query, so screens can't disagree **(my call)**.
A session's own results and History scores stay as saved. The rules:

- **What counts:** every answered question in a finished session, plus every answered question in an unfinished *practice*
  session (a practice answer is final). Unfinished mocks don't count.
- **Left blank** in a mock is not an answer, so it isn't counted as wrong. The mock's own score doesn't change.
- **One answer per question per session.** In practice it is the first try. In a mock it is the final choice.
- **Marked against the bank as it is now.** Compare the text of the chosen answer with the current correct answer.
  Leave the answer out if its text is no longer one of the question's answers, or the question has gone. This stops a corrected
  question leaving wrong stats behind. Past results pages don't change.
- **Hints:** a right answer with a hint still counts as right. The "Needed a hint" tag covers it **(my call)**.
- **Time:** only practice answers are timed, because a mock only saves the last visit to a question. Ignore times over 5 minutes **(my call)**.
- Order is by when answered, oldest first.

"Wrong last time" and "Not seen yet" also use the log. Today they ignore unfinished practice sessions and count blanks as wrong;
that changes to match the rules above **(my call)**.

## Ending a practice session early

The owner decided that answers given in an unfinished practice session are kept when the learner starts a new one.

- The question becomes: "You have a paused practice session. End it and start a new one? Your answers so far will count." Buttons: "Keep it" and "End it".
- **End it** finishes the old session and marks it ended early. Its score covers only the questions answered.
- History shows "Ended early · 5 of 8 right". Opening it shows only the answered questions **(my call)**.
- A practice session with no answers is deleted, as now, and the message leaves out the last sentence.
- Discarding an unfinished mock test is unchanged: it is deleted.

## Strong, weak and the rest

Worked out for each small topic, each big topic (all its questions, each counted once) and each skill,
from **the latest 20 answers** to its questions, so old mistakes fade **(my call)**.

| Label | Rule | Circle |
|---|---|---|
| Not enough answers yet | Fewer than 5 answers | Empty, grey |
| Weak | Under 50% right | A quarter full, red |
| Getting there | 50% up to, not including, 80% | Half full, amber |
| Strong | 80% or more | Full, green |

Compare exact figures, not rounded ones. Colours come from the theme's palette. The circle's fill shows the label without colour, and screen readers get
the words.

**Improving / Slipping:** compare the last 5 answers with the 5 before. At least 2 more right is improving, at least 2 fewer is slipping.
With fewer than 10 answers, neither.

## Stats tags

Each is one small rule about a question. They are kept in one list, in this order:

| Tag | Covers a question when |
|---|---|
| Often wrong | Wrong in at least 2 of its last 3 answers |
| Wrong last time | Its latest answer was wrong |
| Same mistake | The same wrong answer was picked at least twice in its last 5 answers |
| Slow | Its latest timed answer took at least twice the usual time. Usual is the middle value (median) of the last 100 timed answers in this bank. Needs at least 20. |
| Needed a hint | Its latest answer used a hint |
| Not seen yet | Never answered |
| Bookmarked | The learner bookmarked it |

## The practice screen

Replaces the present practice setup. Title "Practise", with the bank's title under it, and "Clear all" when anything is chosen.

**Three tabs: Topics, Skills, Your stats.** A tab shows how many choices are on in it.

- **Topics:** one list. Each row has a circle, the name, how many questions, an arrow and a tick box. Tapping the row
  opens it in place to show its smaller topics; one open at a time. Tapping the box chooses all of it. A part-chosen topic shows a dash and "1 of 3 chosen".
  A topic with no smaller topics has no arrow, and tapping the row ticks it.
- **Skills:** rows with circle, name, count, tick box. If the bank sets difficulty on any question, rows Easy, Medium and Hard follow under "How hard",
  without circles.
- **Your stats:** the stats tags, without circles. Before any answers: "Answer some questions and the app will start to spot patterns here." with
  any rows that do have questions (Not seen yet, Bookmarked).

**How choices combine:** within Topics, Skills or Your stats, a question needs any one of the choices. Across tabs it must
match all. "How hard" counts as its own group. Nothing chosen means everything.

**Never zero:** every count shows what choosing it would give with the other groups' choices applied. Topics with none go dim, stay in place and can't be ticked
(they can still be opened). Skills and stats rows with none are hidden. When a change leaves a chosen skill, difficulty or stats row at
none, it is unticked. If topics are the reason nothing is left, they stay ticked and the skill, difficulty or stats choice gives way.

**The bottom bar** stays in view:

- what's chosen ("Bonding · Often wrong", then "+2" if long, or "All topics")
- an options row: "Up to 20 · Random · No timer". It opens a popup with How many (10, 20, 30, 50, All), Order and Timer, as now.
  The last used options are remembered **(my call)**.
- the button: "Practise 20 questions", with "of 43" above it if there are more. If the learner leaves and comes back, choices start empty.

The bank screen still lists the bank's sections. Tapping one opens this screen limited to that section, shown as
"Section: 4. Protection for safety ✕" at the top of the list. ✕ removes the limit. Everything, including counts, respects it.

Links into this screen: the "Wrong last time" and bookmarked shortcuts arrive with that stats row ticked. If that row has no questions, it arrives
with nothing ticked and a line saying "Nothing wrong last time." or "No bookmarks yet."

The session keeps its present title.

## Sorting the 60 questions

Numbers are the paper numbers. A question can be in more than one place. Sorted by Claude; the owner saw the topics in the mockup.

| Topic | Smaller topics |
|---|---|
| Rules and basics | Scope and aims 1, 2, 3 · Definitions 5, 6 · Planning and design 4, 8, 9, 10, 11, 28 · Using the book 53, 56 |
| Earthing and bonding | Earthing 7, 26, 37 · Bonding 16, 18, 38 · PME supplies 38, 50, 52 |
| Shock protection | Ways to protect 13, 51 · Disconnection times 19, 20 |
| RCDs and AFDDs | RCDs 14, 30, 36, 43 · AFDDs 22, 35 |
| Overload and faults | Overload 21, 24, 40 · Fault current 25, 57, 60 |
| Heat and fire | Fire 22, 23, 35 · Hot surfaces 15 |
| Cables and wiring | Cables and joints 32, 33, 34, 48 · Colours and labels 29, 30, 31 · Voltage drop 59 |
| Switching and safety services | Isolation and switching 17, 27, 39 · Safety services 12, 41 |
| Inspection and testing | Testing 42, 43, 45, 60 · Inspection and forms 44, 58 |
| Special locations | Bathrooms 46, 49 · Caravans 48, 50 · Other places 47, 51, 52 |
| Making your own power | Prosumer installations 53, 54, 55 |

| Skill | Questions |
|---|---|
| Tables | 15, 19, 20, 25, 29, 37, 38, 42, 59 |
| Formulas | 25, 37, 57, 59, 60 |
| Facts to know | all the others |

All old tags are replaced. `paper-qNN` and `check` become labels (Q26 keeps `check`).

---

# Stage 2: Stats

The Progress page becomes **Your stats**, at the same address, with the same bank picker when there is more than one bank.
Three tabs. Circles and labels follow stage 1. All practise buttons open the practice screen with that choice ticked, or,
for a pattern, limited to its questions (shown at the top like a section limit, with ✕).

## Overview

1. **Do this next.** The first of these that fits:
   - the weakest small topic labelled Weak (lowest %, then most answers)
   - the lowest small topic labelled Getting there
   - "Not seen yet", if any questions are unseen
   - "Take a mock test"
   It shows the name, one sentence ("2 of 9 right") and a button. With no answers at all it shows "Not seen yet".
2. **Today:** "13 of 18 right", or "Nothing yet today".
3. **Last 7 days:** % right, and the change from the 7 days before in points. The change needs at least 10 answers in both. The 7 days include today.
4. **Chart:** answers per day (7 days) or per week (6 weeks of 7 days, ending today). One colour, the picked bar stronger.
   Tapping a bar shows "Tue: 21 answered, 16 right (76%)" or "no practice". Today starts picked. Days change at midnight, phone time.
5. **Strongest** and **Most improved** small topics. Most improved is the one labelled Improving with the biggest gain. A card that has nothing to show is left out.
6. **How much of the bank:** "45 of 60 right at least once", as now.
7. **Mock test scores** chart and **History** list, as now.

## Topics

Small topics in groups, worst first inside each: Weak, Getting there, Strong, Not enough answers yet. Empty groups are left out.
Each row: circle, name, bar, "2 of 9 right", %, and Improving or Slipping. Not-enough rows show "3 more answers needed" and no %.
Then **Skills** and **Sections** in the same style, worst first, with not-enough rows last. Tapping a row practises it.

A bank with no topics uses its sections as topics, so its separate Sections group is left out.

## Patterns

Short cards. Each pattern is one rule in a list, like stats tags. A rule gives a title, a sentence, the questions to practise (maybe none) and a size.
Size is how many wrong answers are involved; biggest first, at most 6 cards.

| Pattern | Shows when | Example |
|---|---|---|
| Same mistake | Any question has the Same mistake tag | "You picked the same wrong answer 3 times: *(question)*." If more than one: "and on 2 other questions". |
| A skill trips you up | A skill's score is at least 20 points below all other answers, with at least 10 answers on each side | "Formulas: 31% right, against 76% on everything else." |
| Watch for "NOT" | Questions with NOT or EXCEPT in capitals: at least 3 different ones answered, 5 answers, 20 points below the rest | "Questions with NOT: 2 of 6 right." |
| A skill slows you down | Middle time for a skill is at least 1.5 times the rest, at least 10 timed answers on each side. Size 0. | "Tables: 74 seconds each, against 31 for the rest." |
| Changing your answer | At least 5 changed answers in mocks, and right-to-wrong and wrong-to-right differ. Size is right-to-wrong. No button. | "You changed 7 answers. 5 went from right to wrong." Or: "Changing pays off: 5 of 7 went from wrong to right." |
| Slipping | A small topic is labelled Slipping. One card, the biggest drop. | "Bathrooms: 1 of your last 5 right, 4 of the 5 before." |

Scores inside patterns use all logged answers, not the latest 20 **(my call)**.

With no patterns: "No patterns yet. They start to show after about 30 answers."

Only one question in the real bank uses NOT today, so that pattern can't show until more are added.
Changing your answer, and exact times of day, only work from the stage 1 update on. Everything else uses old answers too.

## Testing

Every rule (tags, labels, log, patterns) gets plain tests with made-up answers, including just under and just over each limit.
Also: database version 1 to 2 with real rows, version 1 backup import, validator messages, live counts and the never-zero rule, a corrected
question re-marking old answers. New screens go in the accessibility, popup and corner tests. The practice options popup must close by tap outside, back and swipe.

## Left to the builder

File layout (suggested: `lib/modules/mcq/tags/` and `lib/modules/mcq/stats/`), class names, how the log is cached, exact spacing and icons.
