# Question writing — design

**Why:** the BS 7671 (2382) bank has 60 questions, exactly one mock exam's worth, so every mock
exam is the same 60. The owner wants a question for every regulation, drafted first by Claude
from the checked text and later added to by hand, with the exam's own weighting so practice and
mock exams lean towards what is examined most.

## Goals

- **Coverage:** one question for every BS 7671 regulation that holds a requirement, every Part 2
  definition and every appendix table, each in its learning-outcome section of
  `banks/bs7671-2382`. About 2,000 targets: 1,693 regulations, about 270 definitions, 61 tables.
- **Two levels of weight:**
  - Each section has a **share**: the learning outcome's percentage of the exam, from the City &
    Guilds 2382-26 handbook. LO1 7%, LO2 3%, LO3 10%, LO4 25%, LO5 23%, LO6 7%, LO7 12%, LO8 13%.
  - Each question has a **weight** from 1 to 5: how likely its topic is to be examined. RCDs and
    other heavily examined topics are 5; rarely asked ones are 1.
  - Both count in mock exams and in practice.
- **Drafting by Claude, prepared now and run later:** a brief, target lists, batches and checking
  commands, so the run can start with one instruction. Nothing is generated now.
- **Writing by hand:** in the Author area, the checked text of a question's regulation beside the
  editor, and a coverage screen of regulations with and without questions.

## Non-goals

- Generating inside the app (no API key, no "Generate" button). Maybe later.
- Amendment 4:2026. The 2382-26 exam is on A4; the owner will add it later. Questions record
  their source so the ones A4 changes can be found then.
- Hiding drafts from learners. Drafts go live (owner's choice) and carry a label until checked.
- Further-learning links in the drafts.

## Anti-goals

- **Copying the book.** Banks are public: questions, answers, hints and explanations are in our
  own words. Regulation and table numbers are cited, never the IET's sentences.
- The checked text, or anything made from it, in a bank, a commit or the learner app.
- A run that eats the usage limit in minutes: one helper at a time, batches sized like the
  proof-reading.

## Constraints

- Banks are YAML in `github.com/lectrical/question-banks` (local copy under
  `Documents/Lectrical/question-banks`), with its own `AGENTS.md` and validator rules.
- Existing question ids never change; new questions get ids from the validator's fix step.
- The checked regulations are local only: `reference-materials/BS 7671.regs/` (one Markdown file
  per chapter, `part-2-definitions.md`, `index.json`). The Author area is Windows only and may
  read them; the learner app never does.
- Commits, pushes and pull requests only as lectrical with the GitHub anonymous address.
- UK English; forui widgets; tests first; the rules in `AGENTS.md`.

## Approaches

1. **Claude Code sessions write the bank files (chosen).** Sonnet helpers work batch by batch from
   a brief, like the proof-reading. Runs on the owner's Claude plan; no keys or app code for
   drafting.
2. A "Generate" button in the Author area calling Claude's API: good for one-off drafts later, but
   needs an API key under the token rules, is paid separately and is more to build.
3. Both: sessions now, the button later. Not now; 2 can be added on top of 1.

## Decided

### Bank format (`packages/bank_format`)

- **`weight`** on a question: a whole number 1–5. Absent means 3, so a bank without weights picks
  exactly as before. The validator refuses anything else; the writer leaves out a 3.
- **`share`** on a section in `bank.yaml`: a whole-number percentage, 1–100. Optional. The shares
  of a bank's top-level sections, when given, must add up to 100 (validator).
- The banks repo's `AGENTS.md` and schema describe both, with the weighting guide below.

### Picking questions (`lib/modules/mcq/engine/selection.dart`)

- **Within a request:** weighted random order without repeats: each question gets the key
  `u^(1/weight)` (`u` random in 0–1) and the highest keys are taken. With every weight 3 this is
  the same as a shuffle. Not random (bank order) stays as it is.
- **Mock exams:** each template section's `count` is drawn as now, weighted within the section.
- **Practice across sections:** when every section taking part has a share, a question's chance
  is its section's share × its weight ÷ the sum of weights in its section, so sections come up in
  their exam proportions however many questions each holds. Otherwise weight alone.
- Tags, "only these questions" and shortfalls behave as now.

### Regulation numbers in references

- A question's `reference` (shown to learners, e.g. `BS 7671 Reg 411.3.2.2`, `Regs 110.1`,
  `Table 41.1`, `Part 2 (Definitions): Earthing`) names what it covers. One parser, in
  `packages/reference_books`, reads the regulation numbers, table ids and definition terms out of
  it. No new field.

### Targets, coverage and checks (`packages/reference_books`, new commands)

- **`question_targets`**: reads `<name>.regs/` and writes `<name>.targets.json`: every regulation
  that holds a requirement (not "Not used", "Deleted" or an empty heading), every Part 2
  definition and every appendix table, each with its learning-outcome section:
  Part 1 → lo1, Part 2 → lo2, Part 3 → lo3, Part 4 → lo4, Part 5 → lo5, Part 6 → lo6,
  Part 7 → lo7, Part 8 and the appendices → lo8. Also writes batches: about 25 targets, never
  across a chapter (section for Part 7).
- **`coverage`**: reads a bank and the targets, prints covered and missing targets by section and
  chapter, and writes the missing ones as batches to run next. A stopped run starts again from it.
- **`copy_check`**: for each question in a bank, finds any run of 8 or more words in its question,
  answers, hint or explanation that also appears in the checked text of its regulation. Any hit
  fails the batch until reworded.

### The drafting brief (`packages/reference_books/tool/question-brief.md`)

For each target in its batch, a helper:

1. Reads the target's checked text (regulation, definition or table) and nothing outside its batch.
2. Writes one question in the bank's style (`AGENTS.md` of the banks repo): one clearly correct
   answer, three believable wrong ones of similar length, a hint that nudges, an explanation that
   teaches why, `reference` naming the regulation. Own words only.
3. Gives it a `weight` by the guide below and labels:
   `claude-draft`, `source: A2:2022+A3:2024`, and `weight: <one-line reason>`.
4. Appends it to the section file for its learning outcome, without an `id`.

After each batch the coordinator runs the bank validator (with the id fix), `copy_check` and
`coverage`, and only then starts the next. One helper at a time, Sonnet, in the background.

### Weighting guide (in the brief, owner can change)

- **5:** RCDs (additional protection, types, ratings), automatic disconnection and disconnection
  times, earth fault loop impedance and maximum Zs, bonding, special locations' core rules
  (bathroom zones, EV charging), inspection and testing sequence and values.
- **4:** cable selection and current-carrying capacity factors, voltage drop, overcurrent and
  fault protection rules, isolation and switching, SPDs, earthing arrangements.
- **3:** general requirements most installations meet; definitions used in the above.
- **2:** less common installations and equipment, informative appendices.
- **1:** rarely examined detail: niche Part 7 sections' minor rules, administrative regulations.
- The existing 60 questions are given weights in the first batch of the run.

### Author area (`lib/modules/mcq/author/`, Windows only)

- **Weight** in the question editor (1–5), and **share** in the bank settings for top-level
  sections, shown with their total.
- **Regulation panel** beside the question editor: the checked text of every regulation, table or
  definition the reference names, read from a local `.regs` folder chosen in Settings. Never sent
  anywhere, never in a bank.
- **Coverage screen:** targets by section and chapter, with or without a question; open a target
  to start a new question with its reference filled in, or to open its existing questions.
- **Unchecked drafts:** the question list can filter on the `claude-draft` label; removing the
  label marks a draft checked.

## Calls made after the builder check (owner to confirm)

1. **What a target is.**
   - A regulation is a target when its title and text together say something: not "Not used",
     not "Deleted", not an empty heading. A parent regulation with its own text counts.
   - A definition is a line of `part-2-definitions.md` that starts `Term. …`; the term is the
     text before the first full stop.
   - A table target is a table whose first page is in the appendices; its text is the checked
     pages `index.json` lists for it.
   - Appendix prose is not a target; its tables and Part 8's regulations are.
   - A regulation's text is its `## <number>` block in the chapter file, which `index.json` maps to
     a file.
2. **What a reference covers.** Every regulation number it names, so `Regs 110.1 and 110.2` covers
   both. A parent number covers the regulations under it (`411.3` covers `411.3.1`, …). Table ids
   cover their table, and `Part 2 (Definitions): <term>` covers that term. A bare chapter, part or
   appendix covers nothing, so such a question doesn't hide gaps.
3. **A target with nothing to ask.** Some regulations only point elsewhere. A helper may skip one,
   with a one-line reason, into `<name>.skipped.json` beside the targets (local, never committed).
   `coverage` counts a skipped target as done and lists the skips for the owner to review.
   Everything else gets a real question; a padded question is worse than a skip.
4. **`copy_check` rules.** Words are compared in lower case with punctuation removed, as unbroken
   runs of 8 or more. There is no allow-list: rewording is always possible. Numbers and short
   defined terms never make an 8-word run on their own.
5. **Picking.**
   - Mock exams use the template's counts, as now; shares count only in practice. Today's counts
     already match the handbook's percentages.
   - In practice a question takes the share of the top-level section it sits under.
   - When some sections taking part have no share, weights alone order the whole pool.
   - Weight and share do not go into progress or the answer log. Phones read them from the bank
     files like any other field.
6. **Labels.** The writer quotes labels that need it (colons, commas), with a round-trip test. The
   question editor gets a "Mark checked" button that removes `claude-draft`.
7. **Publishing.** The trial batch goes on a branch of the banks repo for the owner to check. After
   that, batches go to the main bank as the owner chose. Pushes and pull requests happen only when
   the owner says, as lectrical.
8. **Where the run's files live.** `<name>.targets.json`, the batches and `<name>.skipped.json`
   live in `reference-materials/` beside the `.regs` folder, because they hold regulation titles.

## Left to the builder

- Screen layout of the regulation panel and the coverage screen, within the forui widgets.
- How Settings picks the `.regs` folder (a folder picker like the banks path).
- The exact batch size, if 25 targets proves too big or small in a trial batch.
- Test names and fixtures (made-up regulations only).

## How the run starts later

From `packages/reference_books`: `question_targets`, then `coverage` against the bank to make the
batch list, then a Sonnet session given `tool/question-brief.md` and the batch list, as the
proof-reading was. A trial batch of one chapter first, checked by the owner, before the rest.
