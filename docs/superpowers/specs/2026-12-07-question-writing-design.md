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
  - Each question has a **topic** (RCD protection, cable ratings, …), and each topic has a
    **weight** from 1 to 5: how likely it is to be examined. RCDs and other heavily examined
    topics are 5; rarely asked ones are 1. Within a section, a topic comes up in proportion to its
    weight, however many questions it holds.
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

- **`weight`** on a topic in `bank.yaml` (the existing `topics` list): a whole number 1–5.
  Absent means 3; a smaller topic without one takes its parent's. The validator refuses anything
  else; the writer leaves out a 3. Skills have no weight.
- A question's **topic weight** is the weight of its highest-weighted topic tag, or 3 when it has
  none. Questions keep no weight of their own: to change how often something comes up, change its
  topic's weight, or move the question to another topic.
- **`share`** on a section in `bank.yaml`: a whole-number percentage, 1–100. Optional. The shares
  of a bank's top-level sections, when given, must add up to 100 (validator).
- The banks repo's `AGENTS.md` and schema describe both, with the topic list below.

### Picking questions (`lib/modules/mcq/engine/selection.dart`)

- **Groups:** when any of the bank's topics has a weight, questions within a section are grouped
  by topic (their highest-weighted topic tag, the first on a tie; untagged questions form one
  group of weight 3). Each question's chance is its group's weight ÷ the sum of the weights of the
  groups with candidates ÷ the number of candidates in its group. So RCD protection (5) comes up
  five times as often as a weight-1 topic, even when it holds 5 regulations and the other 95.
  When no topic has a weight there are no groups, and every question in a section is equal, as
  now.
- **Within a request:** weighted random order without repeats: each question gets the key
  `u^(1/chance)` (`u` random in 0–1) and the highest keys are taken. In a bank without topic
  weights or shares every chance is equal, which is the same as today's shuffle. Not random (bank
  order) stays as it is.
- **Mock exams:** each template section's `count` is drawn as now, by topic within the section.
- **Practice across sections:** when every section taking part has a share, a question's chance
  is also multiplied by its top-level section's share, so sections come up in their exam
  proportions however many questions each holds. Otherwise sections count by their questions,
  as now.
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
  Part 7 → lo7, Part 8 and the appendices → lo8. Each target also gets its topic from
  `tool/topics.yaml` (below). Also writes batches: about 25 targets, never across a chapter
  (section for Part 7).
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
3. Tags it with the target's topic, and labels it `claude-draft` and `source: A2:2022+A3:2024`.
4. Appends it to the section file for its learning outcome, without an `id`.

After each batch the coordinator runs the bank validator (with the id fix), `copy_check` and
`coverage`, and only then starts the next. One helper at a time, Sonnet, in the background.

### Topics and their weights (owner can change any weight)

The topics go in the 2382 bank's `topics` list with their weights, so learners can also practise
by topic. Which regulations go under which topic is in `packages/reference_books/tool/topics.yaml`
(numbers only, no text from the book).

How `topics.yaml` matches:
- A key of one or two digits is a part or chapter: `7` is every regulation numbered 7xx, `41` is
  410–419.
- A key of three digits or more is a regulation and everything under it: `411.3.3`, `643`.
- `Appendix N` is that appendix's tables, `Appendix` is any appendix table, and `Part 2` is the
  definitions.
- The longest matching key wins, so `411.3.3` (RCDs) beats `411` (automatic disconnection), which
  beats `41`.

Weights only compare topics in the same section, because each section's share is fixed.

| Weight | Topic id | Title | Covers |
|---|---|---|---|
| 5 | `rcd-protection` | RCD protection | 411.3.3, 411.3.4, 415.1, 522.6.202–204, 531.3, 643.8 |
| 5 | `automatic-disconnection` | Automatic disconnection and earth fault loop impedance | the rest of 411 and 531, 643.7, Appendix 3, Appendix 14 |
| 5 | `protective-bonding` | Protective bonding | 411.3.1.2, 415.2, 544 |
| 5 | `bathrooms` | Bathrooms and shower rooms | 701 |
| 5 | `ev-charging` | Electric vehicle charging | 722 |
| 5 | `testing` | Testing | the rest of 643 |
| 4 | `inspection-certification` | Inspection, certification and periodic inspection | 641, 642, 644, 65 |
| 4 | `earthing-arrangements` | Earthing arrangements and protective conductors | 312, 411.3.1.1, the rest of 54 |
| 4 | `cable-ratings` | Current-carrying capacity and cable sizes | 523, 524, Appendix 4 |
| 4 | `voltage-drop` | Voltage drop | 525, 643.11 |
| 4 | `overcurrent-protection` | Overcurrent protection | 43, 533, 536 |
| 4 | `isolation-switching` | Isolation and switching | 46, 537 |
| 4 | `surge-protection` | Surge protection | 443, 534 |
| 4 | `fire-protection` | Protection against fire and burns, and AFDDs | 42, 527, 532 |
| 3 | `other-shock-protection` | SELV, PELV, double insulation and other shock protection | the rest of 41 |
| 3 | `wiring-systems` | Wiring systems | the rest of 52 |
| 3 | `other-equipment` | Generators, accessories, heaters, luminaires and other equipment | 55 |
| 3 | `scope-principles` | Scope, object and fundamental principles | Part 1 |
| 3 | `supplies-assessment` | Assessment of general characteristics | the rest of Part 3 |
| 3 | `definitions` | Definitions | Part 2 |
| 3 | `swimming-pools-saunas` | Swimming pools and saunas | 702, 703 |
| 3 | `construction-agricultural` | Construction sites and agricultural premises | 704, 705 |
| 3 | `solar-pv` | Solar photovoltaic systems | 712 |
| 3 | `prosumer-installations` | Prosumer's installations | Part 8 |
| 2 | `common-rules-identification` | Common rules, identification and notices | 51, the rest of 53 |
| 2 | `safety-services` | Safety services | 35, 56 |
| 2 | `other-special-locations` | Other special installations and locations | the rest of Part 7 |
| 1 | `voltage-disturbances-emc` | Voltage disturbances and electromagnetic influences | the rest of 44 |
| 1 | `other-appendix-tables` | Other appendix tables | the rest of the appendix tables |

With these, LO4 practice gives RCD protection 5 of its 39 weight points (about 13%), where a
weight on each question would have given it about 2%: it holds 5 of LO4's 329 regulations.
Tried against the checked book's index: every regulation and appendix table falls under one of
these topics.

The existing 60 questions are tagged with topics in the first batch of the run.

### Author area (`lib/modules/mcq/author/`, Windows only)

- **Weight** on each topic in the bank's topic settings (1–5), and **share** in the bank
  settings for top-level sections, shown with their total.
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
   - When some sections taking part have no share, topic weights alone order the whole pool.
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
