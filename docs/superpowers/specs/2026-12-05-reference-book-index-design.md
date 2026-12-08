# Reference book: layered reading, then reg by reg — design

**Why:** questions are written from BS 7671, and a wrong number in a question teaches a
learner the wrong thing. We only have the book as scans, so the text has to be made as
accurate as possible before anything is built on it. The owner asked for a layered
approach: several OCR tools, the outputs compared, proof-read, and combined. Once the
text is right, it is split into regulations so that tools (and I) can look up any
regulation in one step.

## The sources

| File | What it is | Role |
|---|---|---|
| `BS 7671 2018 + 2022.pdf` (copy B) | 613 scanned pages at 150 ppi, plus an OCR text layer iLovePDF added on 380 pages | **Main copy**: the text is read from its pages |
| `BS 7671 2018 amd 2.pdf` (copy A) | The same edition, 609 pages, scanned much more coarsely (41 ppi) | **Cross-check**: a separate scan, so its OCR mistakes are different ones |
| `bs 7671 2018 amendment 3 2024.pdf` (A3) | 10 pages of real digital text (made in InDesign) | **Exact**: two new definitions in Part 2 and new regulation 530.3.201 |

Measured on the 380 pages that have all three copies of copy B: words not in a British
dictionary were 0.51% for the text layer, 0.86% for Windows OCR, 1.28% for Tesseract. A
dictionary can't catch a misread digit, and numbers matter most, so numbers get the
most checking.

## The layers

1. **Read every page with every tool.** Copy B: its text layer, Windows OCR and
   Tesseract. Copy A: Windows OCR and Tesseract. A3: its digital text only, since it is
   exact. Every copy is saved as UTF-8, one file per page. Sideways pages are turned
   upright first.
   - The Windows OCR copies made so far damaged `°`, `Ω` and curly quotes because of the
     console's code page. They are redone with a script that writes UTF-8 itself.
2. **Line up the two scans.** Copy A's pages are matched to copy B's pages by the reg
   numbers and words they share (they drift by up to about 4 pages), giving a page map.
3. **Compare and combine.** For each page of copy B, the five readings are lined up word
   by word. Where they agree, that's the text. Where they differ, the reading most of
   them share wins, with ties going to the text layer, then Windows, then Tesseract,
   then copy A. Every place they differ goes on the page's **doubt list**, and numbers
   are marked separately.
4. **Proof-read against the scan.** For every page, a helper looks at copy B's page
   picture next to the combined text and its doubt list, and writes the corrected page
   in Markdown:
   - The text exactly as printed: no fixing the book's wording, no summarising.
   - **Tables rebuilt as Markdown tables**, cell by cell.
   - Figures kept as a marker line, for example `[Figure: Fig 702.1 — title, page 256]`,
     plus the figure's own labels if it has readable text.
5. **Check the numbers twice.** Every table and every line with a number is read a
   second time by a different helper, which doesn't see the first one's result. Where
   the two disagree, I look at the page and decide, and note it in the report.
6. **Apply amendment 3.** The two new definitions go into Part 2 and regulation
   530.3.201 into Chapter 53, each marked `(A3:2024)`, so the text is the current
   BS 7671:2018+A2:2022+A3:2024. (My call: questions should follow the current
   regulations.)
7. **Split into regulations** (as designed before): one Markdown file per chapter (per
   section for Part 7), `part-2-definitions.md`, and `index.json` listing every
   regulation, table, figure and appendix with its page(s).

## Output

All of it in the git-ignored `reference-materials/`:

- `<book>.textlayer/`, `.text/`, `.tesseract/`: the raw readings (layer 1).
- `BS 7671.checked/page-NNN.md`: the proof-read pages, numbered by copy B's pages.
- `BS 7671.checked/report.md`: one row per page giving which readings it had, how many
  doubts, whether it was proof-read, and how many numbers were checked twice and
  disagreed.
- `BS 7671.regs/`: the chapter files and `index.json` (layer 7).

## How it's done

- **Code** (Dart, in a new package `packages/reference_books/`, with tests on made-up
  text): reading the copies, the page map, the word-by-word comparison and doubt lists,
  applying A3, the split, the report, and the `index_book` command. The OCR scripts
  (Windows OCR, turning pages, the Tesseract Dockerfile) are committed in its `tool/`
  folder.
- **Proof-reading and the second number check** are done by Claude helpers working in
  batches of pages, run by me. Each writes its pages' files; nothing is sent anywhere
  else. (My call: the helpers run on Sonnet, which reads scans well and costs less. I
  settle every disagreement myself.)
- **A trial first:** five varied pages (prose, a big table, a sideways table, a figure,
  definitions) go through every layer. That shows the accuracy and the real cost before
  the whole book is done. Rough guess for the whole book: 4–5 million tokens over a few
  hours.

## Non-goals and anti-goals

- No cutting figures out of pages. A figure is a marker plus its page, and the page is
  rendered when needed.
- No rewording, tidying or "correcting" the book itself. If the book has a typo, the
  text keeps it.
- **Never commit the book or anything taken from it.** BS 7671 is copyrighted. All the
  output stays in `reference-materials/`. Test fixtures use made-up text. No figure or
  table from the book goes into the public question-banks repo.

## Approaches

1. **Layered: OCR, compare, proof-read, check numbers twice (chosen).** Accurate, and
   the doubt lists point the proof-reading at the places most likely to be wrong.
2. Voting between OCR copies only: cheap, but can't fix a digit that every tool
   misreads, and leaves tables broken.
3. Proof-reading straight from the scans with no OCR comparison: loses the doubt lists,
   so mistakes are easier to miss, and every page costs more.

## Left to the builder

Exact matching and voting details, the report's layout, batch sizes for the helpers,
and the command's messages.
