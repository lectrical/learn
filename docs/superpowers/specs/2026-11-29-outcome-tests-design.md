# BS 7671 tests by learning outcome — design (short)

## Why

The owner's BS 7671 exam (City & Guilds 2382) is split into 8 learning
outcomes, each with a fixed number of questions (60 in all). Mock tests in
the app should be built the same way, and the results should be read the
same way as the official feedback sheet: per outcome, each numbered question
marked right or wrong, and a score per outcome.

## Goals

- A BS 7671 bank whose sections are the 8 learning outcomes, with a
  60-question test taking 4, 2, 6, 15, 14, 4, 7, 8 questions from outcomes
  1–8 in that order.
- A "Question feedback" block on the results screen: one row per section, in
  test order, with a chip per question (`number | 1/1 or 0/1 | ✓ or ✗`) and
  the section's percentage.
- Tapping a chip shows that question in the review.

## Non-goals

- Writing the BS 7671 questions. The sections start empty; the owner writes
  them in the Author area.
- Changing how mock tests pick questions. Templates already take a fixed
  count per section and keep sections in order, so numbering already follows
  the outcomes.

## Approaches

1. **Use the existing sections and test templates (chosen).** Outcomes are
   sections; the test is a template. Only the results screen and a new bank
   are needed.
2. Add a separate "learning outcome" field to questions. Rejected: duplicates
   sections and every bank would need migrating.

## Design

- Engine: `questionFeedback(items)` in `engine/scoring.dart` groups items by
  section in order of first appearance, numbering questions by their position
  in the session (1-based), with a `SectionScore` per group.
- Results screen: `QuestionFeedback` widget (`learn/widgets/question_feedback.dart`)
  replaces the "By section" bars and shows for every session.
  - Wide (≥ 600 px): three columns like the official sheet: outcome, chips, score.
  - Narrow (phone): outcome title and score on one line, chips wrapping below.
  - Unanswered questions count as 0/1 ✗.
- Review: `/mcq/session/:id/review?q=<index>` shows just that question.
- Bank `bs7671-2382` in `lectrical/question-banks`, 8 empty sections, one test
  "BS 7671 exam (60 questions)".

## Owner's calls still open

- Time limit and pass mark: placeholders of **120 minutes** and **60 %**,
  changeable in the tests editor.
