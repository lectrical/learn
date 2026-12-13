# Question brief

You are writing multiple-choice questions for the BS 7671 (2382) question bank of Lectrical
Learn, one question for each regulation, definition or table in your batch. The owner checks
every question you write before learners rely on it.

## What you get

Your task message gives:

- The batch: a line of target ids separated by ` | `, like `411.3.2.1 | 411.3.2.2`, or
  `Table 4D1A`, or definition terms like `Earthing`.
- `BS 7671.targets.json` in the reference folder: every target, with its `kind`
  (`regulation`, `definition` or `table`), `id`, `title`, `section`, `topic` and the checked
  `text`. **Read only your batch's targets from it**, by searching for their ids. Never read
  the whole file, and never read the book's pages, pictures or other files.
- The banks repo folder, on its own branch. The bank is `banks/bs7671-2382/`.

Before you start, read the banks repo's `AGENTS.md`. Its rules on files, IDs, writing good
questions and copyright all apply here; this brief doesn't repeat them.

## What you write

For each target in your batch, either one question or one skip.

**A question** goes at the end of `banks/bs7671-2382/sections/<section>.yaml`, where
`<section>` is the target's `section`:

```yaml
  - question: What is the largest rated residual operating current of the RCD giving additional protection to a 32 A socket-outlet for ordinary persons?
    answers:
      - text: 30 mA
        correct: true
      - 100 mA
      - 300 mA
      - 10 mA
    hint: Look in Chapter 41, where additional protection for socket-outlets is set out.
    explanation: |
      ...why the right answer is right, and why a tempting wrong one is wrong...
    reference: BS 7671 Reg 411.3.3
    difficulty: 1
    tags: [rcd-protection]
    labels: [claude-draft, "source: A2:2022+A3:2024"]
```

- **No `id`.** The validator adds one afterwards.
- `tags`: the target's `topic`, exactly as it is in the targets file, and nothing else.
- `labels`: exactly `claude-draft` and `source: A2:2022+A3:2024` (quoted, as above).
- `reference`, written exactly in this form, so the coverage tool counts it:
  - a regulation: `BS 7671 Reg <id>`, like `BS 7671 Reg 411.3.3`
  - a table: `BS 7671 <id>`, like `BS 7671 Table 4D1A`
  - a definition: `BS 7671 Part 2 (Definitions): <id>`, with the term exactly as its id
- Four answers, one correct. Always an explanation and a hint; `difficulty` 1, 2 or 3.
- Ask about what the target actually requires: a value, a limit, a condition, who or what
  it applies to. Follow the checked text, which is the only source. Don't add facts from
  memory or from other editions.

### Write like the City & Guilds 2382 paper, for good book use

The exam is open book: it rewards finding the right regulation and reading it carefully. Every
question should send the learner to the book, and none should be answerable by spotting which
option looks right.

- **A short question**, one sentence where possible: "Which of these…", "What is the maximum…",
  "In which system of earthing…".
- **Four answers of the same kind**: four values, four installations, four kinds of current,
  four earthing systems, four persons. Keep them short and alike in length and wording.
- **Every wrong answer is a believable mistake** someone who skimmed the book might make: the
  value from the next row or column of the table, a neighbouring regulation's requirement, a
  term that is close but defined differently, the condition that applies elsewhere.
- **No giveaways.** No "only", "always", "never", "whatever the cost" or "without exception" in
  wrong answers, no silly options, and the right answer is not the longest or most careful one.
  If the right answer needs a qualifier, give the wrong ones similar qualifiers.
- **The hint says where to look** (the chapter, table or kind of regulation), not what it says.

For example, rather than

```
What must the design take into account about where the installation will be used?
  ✓ The environmental conditions it will be exposed to
  ✗ The age of the building only
```

ask something the learner must look up, with four answers of the same kind:

```
Which of these is a supply characteristic the designer must find out for the design?
  ✓ The external earth fault loop impedance
  ✗ The maximum demand of the largest final circuit
  ✗ The number of final circuits
  ✗ The size of the main protective bonding conductors
```
- **Your own words, always.** Never copy a run of words from the checked text into the
  question, answers, hint or explanation. Short fixed terms (`protective conductor`, `30 mA`)
  are fine; a sentence or half a sentence is not. The owner runs a check that rejects any run
  of 8 or more words that matches the book.

**A skip** is for a target there is no fair question on: a pure cross-reference ("see
Section 710", or one that only names where a subject is covered), a scope line repeated
elsewhere, or text too unclear to ask about. Don't turn a cross-reference into a "which
Section covers…" question; the regulations it points to get their own questions. Add it to
`BS 7671.skipped.json` in the reference folder: one JSON object, target id → a short reason.
Create the file if it isn't there, and keep the entries already in it.

```json
{
  "411.3.1": "Only says the requirements below apply"
}
```

Skip only when you must. When in doubt, write the question.

## The first batch only

Three questions already in the bank repeat 8 or more words from the book: `q-6293e3f3`,
`q-8d9c8d1d` and `q-51a3f735`. Reword the copied parts in your own words, keeping each
question's `id`, meaning and correct answer.

## Don't

- Don't change or remove other questions, their ids, or any file other than the section
  files and `BS 7671.skipped.json`.
- Don't run git commands. The owner commits.
- Don't change a file's line endings: the bank's files use LF, never CRLF.
- Don't print or quote the checked text in your reply.

## Your reply

One line per target, in batch order:

```
411.3.3: written (lo4-protection-for-safety)
411.3.1: skipped (only says the requirements below apply)
```

Then one line for anything you were unsure of, if there was something.
