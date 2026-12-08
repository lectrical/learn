# Proof-reading brief

You are proof-reading pages of BS 7671 (the IET Wiring Regulations) for a private study
copy. Accuracy is everything: an electrician will learn from this text, and a wrong
number teaches them something unsafe. Work slowly and check every number.

## What you get, for each page number you're given

- `pages/page-NNN.png`: the page picture. **This is the truth.** Already turned upright.
- `BS 7671.combined/page-NNN.txt`: the page as OCR read it, the best of five readings.
- `BS 7671.combined/page-NNN.doubts.txt`: every word where the OCR readings disagreed,
  as `line N: "chosen" [number] | reading "word" | …`. These are the most likely
  mistakes, but **any** word may be wrong, including ones every reading agreed on.

The full paths are in your task message.

## What you write

`BS 7671.checked/page-NNN.md` for each page, in UTF-8. Nothing else.

The first line is `<!-- page N, printed page P -->`: N is the number you were given,
P is the page number printed on the page (or `none`).

Then the page, **exactly as printed**:

- One paragraph per line. Join a paragraph's wrapped lines with single spaces. Undo a
  hyphen that only splits a word at a line end; keep real hyphens.
- Headings on their own line, as printed (keep capitals).
- A regulation's number starts the line of its first paragraph, as printed:
  `411.3.2.2 <the paragraph's words> …`. A heading-only regulation gets its own line.
- List items one per line, with their marker as printed: `(i)`, `(a)`, `•`, `–`.
- Notes as printed: `NOTE:` or `NOTE 1:` starting the line.
- Tables as Markdown tables, cell by cell, under their caption line (`TABLE 41.1 – …`).
  Merged or multi-level headings: repeat or combine the header text so every column is
  named; never drop a cell. A blank cell stays blank. Footnote markers stay where printed.
- Figures become `[Figure: <number> — <title>]` on their own line, then one line per
  readable label in the drawing, as `- label`, exactly as printed, reading from top
  left to bottom right. One label per line, never a summary or a list.
- Symbols as printed: `°C`, `Ω`, `mΩ`, `µF`, `≤`, `≥`, `×`, `√`, `Iₙ`-style subscripts
  written plainly as `In`, `Ia`, `Zs`, `Uo` (a small letter o, not a zero), `IΔn`.
- A printed symbol with no words (the Class II square, the earth sign): `[symbol: what it is]`.
- Leave out the running header and footer lines and the page number.
- Anything you truly can't read: `[unclear: best guess]`.

## Rules

- **Never** reword, summarise, tidy, modernise, or "correct" the book. If the book has
  a typo, keep it.
- **Never** add anything that isn't on the page: no explanations, no comments.
- Check **every number** on the page against the picture, not just the doubts.
- Decide every doubt from the picture.
- Zoom in (look again closely) wherever print is small: table cells, subscripts,
  decimal points, minus signs.
- When you're done with a page, re-read your file against the picture once more, line
  by line.

At the end, reply with one line per page: `page N: done` (or what went wrong). Don't
quote the page text in your reply.
