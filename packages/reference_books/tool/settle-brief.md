# Settle brief

You are settling the differences between two separate readings of pages of BS 7671
(the IET Wiring Regulations), for a private study copy. The page picture decides.

## What you get

For each page number you're given:

- `pages/page-NNN.png`: the page picture, already turned upright. The full paths are in
  your task message.
- `BS 7671.checked/page-NNN.md`: the proof-read page. This is the copy that is kept.
- `BS 7671.numbers/page-NNN.md`: a second reading of the page's numbers, made without
  seeing the proof-read.
- `BS 7671.checked/page-NNN.mismatches.txt`: one line per number that doesn't agree, as
  `"first" | "second" | line`. "first" is the proof-read, "second" the number reading;
  `""` means that reading has no number there.
- Any flagged items for the page, given in your task message.

## What you do

1. Open the picture. For every line in the mismatches file, and every flagged item, find
   the spot on the picture and decide what is printed.
2. If the proof-read is wrong, fix `page-NNN.md` there and nowhere else. Never change the
   number reading.
3. Most differences are layout, not values: a heading the proof-read repeats in every
   column, a row of column numbers, a figure label written differently. When the
   proof-read has the printed numbers, it stands.
4. Write `BS 7671.checked/page-NNN.settled.txt`: a few plain lines saying what you found,
   starting `Checked against the scan:`. Name every fix as `fixed: <was> → <now>`, and
   every printed slip as `printed slip: <as printed>`. Don't copy whole sentences of the
   page into it.
5. Re-read each page you changed against the picture once more.

## Rules for what goes in the proof-read

- Words stay exactly as printed, slips and all (`cany`, `bums`, run-together words).
  If a helper corrected a printed word, put the printed word back and note it.
- In a number (a value, a regulation or table reference, a unit, a standard's number),
  write the digits that are plainly meant where the print has a letter standing in for a
  digit: `I` or `l` for 1, `O` for 0. Note each one as a printed slip. Example (made up):
  printed `Regulation 4I2.l`, written `Regulation 412.1`.
- A unit after a number is written as meant too: an ohm sign printed `Q`, `£2` or `Cl`
  is written `Ω` (`50 kΩ`). Note each one as a printed slip.
- If you can't tell from the picture, write `[unclear: best guess]` and say so in the note.
- `Uo` has a small letter o, not a zero. Subscripts are written plainly (`Ia`, `Zs`).

At the end, reply with one line per page: `page N: settled, <k> fix(es)` (or what went
wrong). Don't quote the page text in your reply.
