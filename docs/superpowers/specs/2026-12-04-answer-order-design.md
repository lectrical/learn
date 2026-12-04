# Answer order — design

**Why:** answers are shuffled every time. The owner wants them to stay in the
bank's order by default (A, B, C, D as written), with a way to shuffle them,
and the choice should be easy to find and stay until changed.

## What the learner sees

- Practise → the options line reads e.g. "Up to 20 · Random · Answers fixed · No timer".
  Tapping it opens Options, where:
  - "Order" is renamed **Question order** (Random / In order).
  - A new **Answer order** row has **Fixed** / **Shuffled**, Fixed to start with.
- Mock test setup shows the same Fixed / Shuffled pills under **Answer order**,
  above the papers.
- One saved setting behind both screens (`shuffleAnswers`, false by default).

## Rules

- `keep_order` questions are never shuffled, whatever the setting.
- The order is fixed when a session starts (it's saved in each question's
  snapshot), so past sessions keep the order they were shown in, and an open
  session keeps its order if the setting changes.
- Every session started (practise, mocks, "practise my mistakes") follows the setting.

## Approaches

1. **One setting read where sessions start (chosen).** `startSession` reads the
   setting and passes it to `SessionRepository.start`, which passes it to
   `snapshotOf`. One place, so no screen can forget it.
2. Each setup screen passes its own flag: four call sites to keep in step.
3. A per-bank or per-session choice: more to pick each time; the owner wanted
   one choice that stays.

## Note

A fixed order lets learners learn positions rather than answers (in the banks
today the correct answer is A 18, B 26, C 26, D 7 times). Shuffled is one tap away.
