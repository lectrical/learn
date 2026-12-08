# Numbers brief

You are checking the numbers on pages of BS 7671 (the IET Wiring Regulations) for a
private study copy. Someone else has transcribed these pages; your separate reading is
compared with theirs, so **you must not look at any other transcription**. Do not open
anything in `BS 7671.checked`, `BS 7671.combined`, or any other text of these pages.

## What you get

- `pages/page-NNN.png` for each page number you're given: the page picture, already
  turned upright. The full paths are in your task message.

## What you write

`BS 7671.numbers/page-NNN.md` for each page, in UTF-8. Nothing else.

In page order, top to bottom:

- **Every table**, as a Markdown table, cell by cell, with its caption line above it.
  Every column named; a blank cell stays blank. A row of column numbers (1, 2, 3 …) is
  a row of its own, every number in it.
- **Every figure** as `[Figure: <number> — <title>]` on its own line, then one line
  per label in the drawing that contains a digit, as `- label`, exactly as printed,
  reading from top left to bottom right. One label per line, never a summary or a list.
- **Every other line of the page that contains a digit**, exactly as printed:
  regulation numbers, values, units, dates, references like `Table 41.1` or
  `Regulation 411.3.2`. Join a paragraph's wrapped lines when a number would otherwise
  be split.
- A printed symbol with no words (the Class II square, the earth sign): `[symbol: what it is]`.
- Leave out the running header, footer and the page number.

Copy each number exactly as printed: keep decimal points, commas, minus signs,
fractions and units (`0.4 s`, `1,000 mA`, `−5 °C`, `2.5 mm²`). Write subscripts
plainly: `In`, `Ia`, `Zs`, `Uo` (a small letter o, not a zero), `IΔn`. Look closely at small
print, subscripts and table cells. Anything you can't read: `[unclear: best guess]`.

At the end, reply with one line per page: `page N: done` (or what went wrong). Don't
quote the page text in your reply.
