# Reference book, reg by reg — design

**Why:** questions are written from BS 7671, which we only have as scanned PDFs. They
have been turned into plain text page by page (Windows OCR, Tesseract, and the PDF's own
text layer where it has one). Finding a regulation in that text means hunting through
pages and three copies. Splitting the book into regulations once makes every later tool
(a command-line search, an MCP server, me drafting questions) a simple lookup.

## Goals

- Every regulation as its own entry: number, heading line, text, page(s).
- An index of every regulation, table, figure and appendix with its page(s), so
  "where is Fig 702.1?" or "what page is 411.3.2.2 on?" is one lookup.
- Readable by people in an editor, searchable with plain text search, loadable by tools.
- Repeatable for another book or a later amendment: one command.

## Non-goals and anti-goals

- No rebuilding tables. They come out of OCR one cell per line; a table is listed by
  number, title and page, and read from the page picture.
- No cutting figures out of pages. Each page is ~60 picture strips, so a figure can't be
  lifted out cleanly. Figures are listed by number, title and page, and the page is
  rendered as a picture when needed.
- No figure descriptions yet (a possible later step: a line on each figure in my own words).
- **Never commit the book or anything taken from it.** BS 7671 is copyrighted. The output
  goes in the git-ignored `reference-materials/` folder. Test fixtures use made-up text.
  No figure from the book ever goes into the public question-banks repo; a question that
  needs a diagram gets our own drawing.

## Output

For a book named `BS 7671 2018 + 2022`, the folder
`reference-materials/BS 7671 2018 + 2022.regs/` holds:

- One Markdown file per chapter for Parts 1–6 (`41.md` holds every 41x reg) and one per
  section for Part 7 (`701.md`):

  ```
  # Chapter 41

  ## 411.3.2.2 <rest of the heading line>  (page 65)
  <text of the regulation>
  ```

- `part-2-definitions.md`: the text of the definitions pages, under `## Page N` headings
  (definitions aren't numbered, so they aren't split).
- `index.json`: `regs` (number → title, pages, file), `tables` and `figures`
  (e.g. "Table 41.1" → title, pages), `appendices` ("Appendix 4" → pages), and how many
  pages came from each text copy.

Page numbers are the PDF's page numbers (what `pdftoppm -f N` uses), not the printed ones.

## How the text is chosen and split

- **Per page, one copy:** the PDF's text layer if the page has one, else Windows OCR,
  else Tesseract (if Windows gave next to nothing).
- **A regulation starts** at a line beginning with a reg number (`411.3.2.2`,
  `701.411.3.3`, `722.531.3.101`) and runs to the next one, across pages if need be.
- **Stray matches are dropped by order.** Real reg headings run in increasing order
  through the book; a reg number that starts a line inside body text, the contents or
  the index breaks that order. The split keeps the longest run of reg numbers in
  increasing order (compared number by number, so 411.3.2.10 comes after 411.3.2.9) and
  treats the rest as ordinary text.
- **Tables and figures:** lines beginning `TABLE`/`Table` or `Fig`/`Figure` with a number;
  the rest of the line is the title; repeats (continued tables) add pages.
- **Appendices:** lines beginning `APPENDIX n` mark where each starts.

## Approaches

1. **Markdown per chapter + `index.json` (chosen).** People can read it, plain search
   works on it, tools load the index.
2. A SQLite search database: faster search, but not readable in an editor, and a new
   dependency.
3. One large JSON file: fine for tools, awkward for people and for search.

## Where the code lives

- A new pure Dart package, `packages/reference_books/`, with `bin/index_book.dart`:
  `dart run reference_books:index_book <reference-materials folder> "<book name>"`.
  It reads `<book>.textlayer/`, `<book>.text/` and `<book>.tesseract/`, and writes
  `<book>.regs/`.
- The OCR steps already used are committed beside it in `tool/` so they can be run again:
  the Windows OCR script, the page-turning script for sideways pages, and the Dockerfile
  that builds Tesseract from Debian's packages.
- Its tests run in CI like `bank_format`'s.

## Left to the builder

Exact regex details, how `index.json` is pretty-printed, and the command's messages.
