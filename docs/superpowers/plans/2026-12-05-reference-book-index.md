# Reference books: layered reading, then reg by reg — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the most accurate text of BS 7671:2018+A2:2022+A3:2024 from three PDFs, by OCR, comparison, proof-reading and a second check of the numbers. Then split it into regulations with an index.

**Architecture:**
- **Code:** a new pure Dart package, `packages/reference_books/`, does every step a program can do. It reads the copies, matches pages between the two scans, compares readings word by word, compares number checks, writes the report, applies amendment 3, and splits and indexes. Each step is a small tested function with a thin command around it.
- **Proof-reading** and the **second number check** are done by Claude helpers (Sonnet) in batches, following brief files committed in `tool/`. I settle every disagreement myself.

**Tech Stack:** Dart 3.14 (`C:/dev/flutter/bin/dart.bat`), `args`, `path`, `test`, `lints`. Windows PowerShell 5.1 for Windows OCR. Docker (Debian trixie) for Tesseract. Poppler (`pdftoppm`, `pdftotext`). The Agent tool for helpers.

**Spec:** `docs/superpowers/specs/2026-12-05-reference-book-index-design.md`

## Global Constraints

- **Copyright:** never commit any PDF, any text taken from them, page pictures, or helper output.
  - Everything made from the books goes in the git-ignored `reference-materials/`.
  - Page pictures go in the scratchpad.
  - Test fixtures use made-up text only.
- **Book names:**
  - Main copy: `BS 7671 2018 + 2022` (613 pages).
  - Cross-check copy: `BS 7671 2018 amd 2` (609 pages).
  - Amendment: `bs 7671 2018 amendment 3 2024` (10 pages, digital text).
  - Combined output name: `BS 7671`.
- **Reading folders:** `<book>.textlayer/`, `<book>.text/` (Windows OCR) and `<book>.tesseract/`, with one `page-NNN.txt` per page.
- **Reading labels and priority,** used everywhere: `layer`, `windows`, `tesseract`, `cross-windows`, `cross-tesseract`.
- **Page numbers** are the main copy's PDF page numbers, as `pdftoppm -f N` uses them.
- **Text kept exactly as printed:** no rewording or "correcting" the book, and the book's own typos are kept.
- **Code:** UK English everywhere. Plain readable code. Format by hand to 120 columns. Failing test first. The PowerShell and Docker tools and the helper briefs are exempt from tests: they're checked by running them.
- Commits end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Review Focus

1. **A digit misread the same way by several tools** (for example `0.4` read as `0.04`). The vote can pick it, so it must still show on the doubt list whenever any reading differs, and the number check must catch it. Tested in Tasks 4 and 5.
2. **A page where the readings are badly out of step** (a table read in a different order). The comparison must not crash or drop text: the base reading's text is always kept and unmatched parts become doubts. Tested in Task 4.
3. **A cross-check page that doesn't match anything** (blank pages, different front matter). It's left unmapped and simply not used. Tested in Task 3.
4. **The number check finding a number in one transcription and not the other.** It's reported as a mismatch, not ignored. Tested in Task 5.
5. **Amendment 3's regulation 530.3.201** goes into Chapter 53 in number order, marked `(A3:2024)`. If a regulation of that number already exists, it's replaced, not duplicated. Tested in Task 9.

---

### Task 1: OCR tools committed, Windows copies redone in UTF-8

**Files:**
- Create: `packages/reference_books/tool/ocr_windows.ps1`
- Create: `packages/reference_books/tool/tesseract/Dockerfile`
- Create: `packages/reference_books/tool/ocr_tesseract.sh` (runs inside the container)
- Create: `packages/reference_books/tool/text_layer.sh`
- Create: `packages/reference_books/tool/README.md`

**Interfaces:**
- Produces:
  - `<book>.text/page-NNN.txt`: UTF-8 without a BOM, `\n` line endings, every page.
  - `<book>.text/turned.txt`: the pages that were turned, one number per line.

- [ ] **Step 1: `ocr_windows.ps1`**, for Windows PowerShell 5.1.
  - Parameters: `-Pdf -Out -Poppler [-Dpi 150] [-From 1] [-To <last>]`.
  - For each page:
    - Skip it if `page-NNN.txt` exists and isn't empty.
    - Render it with `pdftoppm -f N -l N -r Dpi -png -singlefile` into a temporary folder.
    - OCR it with `Windows.Media.Ocr`, using the same WinRT calls as the scratchpad `ocr_page.ps1`.
    - If the result has fewer than 10 words, turn the picture clockwise with `System.Drawing` `RotateFlip(Rotate90FlipNone)` and OCR it again. Keep whichever version has more words, and add the page to `turned.txt` if the turned one won.
    - Write the file with `[IO.File]::WriteAllText(path, text, (New-Object Text.UTF8Encoding $false))`.
  - Print `pages: N, turned: N, near-empty: N`.
- [ ] **Step 2: The Tesseract tools.**
  - `Dockerfile`: `FROM debian:trixie`, then install `tesseract-ocr tesseract-ocr-eng poppler-utils netpbm` with no recommends.
  - `ocr_tesseract.sh <pdf> <out> <dpi> [turned.txt]`: for each page with no file yet, `pdftoppm -gray -r dpi`. Pages listed in `turned.txt` are turned with `pamflip -cw`. Then `tesseract … -l eng`.
  - `text_layer.sh <pdf> <out>`: `pdftotext -f N -l N`, keeping only pages with more than 20 words.
  - `README.md`: the build and run commands for all three, the DPI used for each book (main 150 Windows / 300 Tesseract, cross 82 / 164), and the copyright rule.
- [ ] **Step 3: Redo Windows OCR for both books.** Write into `<book>.text.new`, in the background, then swap it in for `<book>.text`.
  - Expected: about 53 pages turned for the main copy and 0–1 for the cross copy.
- [ ] **Step 4: Check the Tesseract tool.** Run `ocr_tesseract.sh` for the main copy on pages 74 and 464 into a scratch folder, with `turned.txt`.
  - Expected: page 464 reads upright, and both pages are within 2% of the word counts of the existing `.tesseract` files.
- [ ] **Step 5: Check the encoding** with Python over every reading folder.
  - Expected: 0 files that aren't UTF-8, 0 BOMs, 0 `\r` in `.text`, and `°` on more than 50 pages of the main copy's `.text`.
- [ ] **Step 6: Commit** `feat: commit the OCR tools; Windows OCR now writes UTF-8`.

### Task 2: Package, reg numbers, reading copies, CI

**Files:**
- Create: `packages/reference_books/pubspec.yaml`
  - `name: reference_books`, `publish_to: none`, sdk `^3.9.0`
  - executables: `combine`, `compare_numbers`, `report`, `index_book`
  - deps: `args: ^2.7.0`, `path: ^1.9.1`; dev: `lints: ^6.1.0`, `test: ^1.33.0`
- Create: `analysis_options.yaml` (`include: package:lints/recommended.yaml`) and `lib/reference_books.dart`, which exports `src/`.
- Create: `lib/src/reg_number.dart`, `lib/src/copies.dart`
- Test: `test/reg_number_test.dart`, `test/copies_test.dart`, `test/helpers.dart` (`String tempFolder()` with `addTearDown` delete; `void writePage(String dir, int n, String text)`)
- Modify: `.github/workflows/tests.yml`
  - Before "Analyse": `dart pub get` in `packages/reference_books`.
  - After "Bank format tests": "Reference books analyse" (`dart analyze`) and "Reference books tests" (`dart test`), one command per step.
- Modify: `.github/dependabot.yml`: add `- /packages/reference_books`.

**Interfaces:**
- Produces:
  - `String? regAtStart(String line)`: after leading spaces, three digits then 1–4 groups of `.digits`, followed by whitespace or the end of the line.
  - `int compareRegs(String a, String b)`: compares number by number; a prefix comes first.
  - `String chapterFile(String reg)`: `'701.md'` for a first digit of 7, otherwise the first two digits plus `'.md'`.
  - `int wordCount(String text)`: counts whitespace-separated words.
  - `Map<int, List<String>> readCopy(String dir, {String extension = '.txt'})`:
    - Reads `page-NNN<extension>` by page number, as UTF-8 with `allowMalformed: true`.
    - `\r` is removed, lines are trimmed at the right, and a missing folder gives `{}`.
  - `class BookReadings { final int pageCount; final Map<String, Map<int, List<String>>> byLabel; }`
  - `BookReadings readBook(String folder, String name, {String labelPrefix = ''})`:
    - Labels are `'${labelPrefix}layer'`, `'${labelPrefix}windows'` and `'${labelPrefix}tesseract'`.
    - `pageCount` is the highest page found.
    - Throws `StateError('No text copies found for $name')` when there are none.

- [ ] **Step 1: Failing tests**
  - Reg numbers:
    - `regAtStart` gives `'411.3.2.2'`, `'701.411.3.3'` and `'722.531.3.101'`, and `null` for `'411 Chapter'`, `'see 411.3.2'`, `'4113.2'`, `'411.3.2x'`, `'41.1 Table'` and `''`.
    - `compareRegs`: `'411.3.2.9' < '411.3.2.10'`, `'411.3' < '411.3.1'`, and `'701.1' > '522.6'`.
    - `chapterFile`: `'41.md'`, `'13.md'`, `'701.md'`, and `'82.md'` for 826.1.1.
  - `copies_test`:
    - `'reads every reading of a book by label'`
    - `'reads damaged UTF-8 and Windows line endings'` (bytes `[0x31,0x0D,0x0A,0xFF]`)
    - `'counts pages up to the highest found'`
    - `'says when no copies exist'`
    - `'prefixes labels for the cross-check copy'` (`cross-windows`)
- [ ] **Step 2: Run** `cd packages/reference_books; dart pub get; dart test`. Expected: FAIL to compile.
- [ ] **Step 3: Implement**, including the CI and Dependabot changes.
- [ ] **Step 4: Run** `dart test; dart analyze`. Expected: PASS, no issues.
- [ ] **Step 5: Commit** `feat: reference_books package: reg numbers and reading copies`.

### Task 3: Matching the cross-check copy's pages

**Files:**
- Create: `lib/src/page_map.dart`
- Test: `test/page_map_test.dart`

**Interfaces:**
- Consumes: `BookReadings`.
- Produces: `Map<int, int> mapPages(BookReadings main, BookReadings cross, {int window = 8, double minScore = 0.25})`, giving main page → cross page.
  - A page's fingerprint is the set of lowercase words of 4+ letters and reg numbers, from all its readings together.
  - Score is |A∩B| / |A∪B|, against cross pages within main ± `window`.
  - The best score wins, and ties go to the nearer page. A best score below `minScore`, or a page with an empty fingerprint, leaves the page unmapped.

- [ ] **Step 1: Failing tests** (made-up pages):
  - `'maps pages that drift by two'`
  - `'leaves a blank page unmapped'`
  - `'leaves a page with no likeness unmapped'`
  - `'prefers the nearer page on a tie'`
- [ ] **Step 2: Run.** Expected: FAIL to compile.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run.** Expected: PASS.
- [ ] **Step 5: Commit** `feat: match pages between two scans`.

### Task 4: Comparing readings word by word, and the `combine` command

**Files:**
- Create: `lib/src/combine.dart`, `bin/combine.dart`
- Test: `test/combine_test.dart`, `test/combine_cli_test.dart`

**Interfaces:**
- Consumes: `readBook`, `mapPages`, `wordCount`.
- Produces:
  - `List<int?> alignTokens(List<String> base, List<String> other)`: for each base token, the matching `other` index, or `null`.
    - First, the longest common subsequence of equal tokens, by dynamic programming over the two lists.
    - Then, inside each gap between matches where both sides have the same number of tokens, pair them one to one.
  - `class Doubt { final int line; final String chosen; final Map<String, String> readings; final bool number; }`
    - `line` is 1-based in the combined text.
    - `number` is true when any reading contains a digit.
  - `class CombinedPage { final List<String> lines; final List<Doubt> doubts; final String base; }`
  - `CombinedPage combinePage(Map<String, List<String>> readings)`, where the keys are labels:
    - **Base:** the first label in priority order with 20+ words. If none has, the reading with the most words, or an empty page.
    - **Lines:** the base's line structure is kept. Each base token is replaced by the winner of a vote among the readings aligned to it.
    - **Vote:** the most common string wins, with ties going in priority order.
    - **Doubts:** a doubt is made whenever the aligned readings aren't all identical. Base tokens with no partner in any reading aren't doubts.
- Command: `dart run reference_books:combine <folder> --main "<book>" --cross "<book>" --out "<name>"`
  - Writes `<folder>/<name>.combined/page-NNN.txt` and `page-NNN.doubts.txt`.
  - A doubt line reads `line 12: "0.4" [number] | layer "0.4" | windows "0.04" | tesseract "0.4"`.
  - Also writes `pagemap.json`.
  - Prints the pages written, the total doubts and the number doubts.
  - Exits 64 on wrong usage, 1 when there are no copies.

- [ ] **Step 1: Failing tests**
  - `'aligns equal words and pairs same-length gaps'`
  - `'takes the reading most of them share'`
  - `'breaks a tie by priority'`
  - `'lists every disagreement, even one the vote settles'`: three readings say `0.4` and one says `0.04`. The chosen word is `0.4`, and there's a doubt with `number: true`.
  - `'keeps the base text when readings are out of step'`: another reading has the same words in a different order. Every base word is still in `lines`.
  - `'falls back when the text layer is missing'`: the base is `windows`.
  - `'an empty page gives no lines and no doubts'`
  - CLI: `'writes combined pages, doubt lists and the page map'` (a made-up two-book folder), and usage gives exit 64.
- [ ] **Step 2: Run.** Expected: FAIL to compile.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `dart test; dart analyze`. Expected: PASS.
- [ ] **Step 5: Real run**, from `packages/reference_books`:

```powershell
dart run reference_books:combine ../../reference-materials --main "BS 7671 2018 + 2022" --cross "BS 7671 2018 amd 2" --out "BS 7671"
```

  - Expected: 613 pages written, and most pages mapped.
  - Spot-check that page 65 is mapped to cross page 64 or 65.
  - Write the doubt totals in the ledger.
- [ ] **Step 6: Commit** `feat: combine readings word by word with doubt lists`.

### Task 5: Helper briefs, the number comparison, and the report

**Files:**
- Create: `packages/reference_books/tool/proofread-brief.md`, `tool/numbers-brief.md`
- Create: `lib/src/numbers.dart`, `lib/src/report.dart`, `bin/compare_numbers.dart`, `bin/report.dart`
- Test: `test/numbers_test.dart`, `test/report_test.dart`

**The proof-read brief** (`proofread-brief.md`) says:
- **Inputs:** for each page, the page picture `pages/page-NNN.png` (200 dpi), `BS 7671.combined/page-NNN.txt` and `page-NNN.doubts.txt`.
- **Output:** `BS 7671.checked/page-NNN.md`.
- **Rules:**
  - Copy the page exactly as printed, and decide every doubt from the picture.
  - One paragraph per line. Headings on their own line.
  - A regulation's number starts the line of its first paragraph, as printed.
  - List items one per line.
  - Tables as Markdown tables, cell by cell, under their caption line.
  - Sideways pages are read upright.
  - Figures become `[Figure: <number> — <title>]` plus any readable labels.
  - Leave out running headers, footers and the page number. The first line is `<!-- page N, printed page P -->`.
  - Anything unreadable becomes `[unclear: best guess]`.
  - Never reword, never fix the book, never add anything.

**The numbers brief** (`numbers-brief.md`):
- **Inputs:** only the page picture. It must not open `.checked` or `.combined`.
- **Output:** `BS 7671.numbers/page-NNN.md`.
- **Content:** every table as a Markdown table, and every other line that contains a digit, in page order, exactly as printed. Nothing else.

**Interfaces:**
- Produces:
  - `class NumberMismatch { final String first; final String second; final String context; }`
  - `List<NumberMismatch> compareNumbers(String first, String second)`:
    - Number tokens are maximal runs matching `\d+(?:[.,]\d+)*`, in order.
    - They're aligned with `alignTokens`. Every unaligned or unequal token on either side is a mismatch, with an empty string for the missing side.
    - `context` is the line of `first`, or of `second`, that the token is on.
  - Command `compare_numbers <folder> "<name>"`:
    - For every page that has both `.checked/page-NNN.md` and `.numbers/page-NNN.md`, write `.checked/page-NNN.mismatches.txt`, which is empty when they agree.
    - Print a total.
  - `String renderReport(...)` and command `report <folder> "<name>"`:
    - Writes `.checked/report.md`, one row per page: base reading, doubts (all/number), proof-read yes/no, numbers checked yes/no, mismatches, and settled.
    - **Settled** means a `page-NNN.settled.txt` exists. That's where I note how each mismatch was decided.
    - Then a totals line.

- [ ] **Step 1: Failing tests**
  - `'finds a number that differs'`
  - `'finds a number only one side has'`
  - `'no mismatches when the numbers agree, whatever the words'`
  - `'reads 1,000 and 0.4 as single numbers'`
  - `report`: `'one row per page with totals'` and `'marks pages settled when a settled note exists'`
- [ ] **Step 2: Run.** Expected: FAIL to compile.
- [ ] **Step 3: Implement** the code, and write both briefs.
- [ ] **Step 4: Run** `dart test; dart analyze`. Expected: PASS.
- [ ] **Step 5: Commit** `feat: number comparison, report and helper briefs`.

### Task 6: Trial on five pages — then STOP for the owner

- [ ] **Step 1: Render the pages.** Render main-copy pages 65 (prose), 74 (prose and a table), 464 (a sideways table), 256 (a figure) and 35 (definitions) at 200 dpi into the scratchpad `pages/`. Turn page 464 upright with the same `System.Drawing` call.
- [ ] **Step 2: Proof-read.** Send one Sonnet helper (`Agent`, `model: sonnet`) with `proofread-brief.md` and the five page numbers. Paths are absolute.
- [ ] **Step 3: Check the numbers.** Send a second, separate Sonnet helper with `numbers-brief.md` and the same pages.
- [ ] **Step 4: Compare and report.** Run `compare_numbers` and `report`. Settle each mismatch by looking at the page myself, and write `page-NNN.settled.txt`.
- [ ] **Step 5: Review by hand.**
  - Read each `.checked` page against its picture. Count every remaining error, separating numbers from words.
  - Write down the tokens and time each helper used, from their results.
- [ ] **Step 6: STOP.** Report to the owner: errors found, mismatches, tokens and time per page, and the estimate for all 613 pages. **Continue to Task 7 only on their yes.** This is the spending decision.

### Task 7: The whole book (after the owner's yes)

- [ ] **Step 1: Render** every main-copy page at 200 dpi into the scratchpad `pages/`. Pages in `turned.txt` are turned upright.
- [ ] **Step 2: Proof-read** in batches of 10 pages per Sonnet helper, at most 5 running at once, skipping pages already in `.checked`. After each wave, check the files exist and start with `<!-- page`, and send any missing pages again.
- [ ] **Step 3: Check the numbers** in the same way with `numbers-brief.md`, into `.numbers`.
- [ ] **Step 4: Compare and settle.** Run `compare_numbers`, settle every mismatch from the page picture, and write the settled notes. Then run `report`.
  - Expected: every page proof-read, numbers checked, and every mismatch settled.
- [ ] **Step 5: Tidy up.** Delete the scratchpad `pages/`. No commit: the output is git-ignored.

### Task 8: Finding markers and splitting into regulations

**Files:**
- Create: `lib/src/markers.dart`, `lib/src/split.dart`
- Test: `test/markers_test.dart`, `test/split_test.dart`

**Interfaces:**
- Consumes: the checked pages, as `Map<int, List<String>>` from `readCopy(<name>.checked, extension: '.md')`, plus `regAtStart` and `compareRegs`.
- Produces:
  - `Map<int, int> findParts(Map<int, List<String>> pages)`:
    - Part number → the first page from 15 on with a line matching `^PART\s*(\d+)\s*$` or `^PART\s*(\d+)\s+[-–—]`.
    - Lines like `PART 1:` are ignored: they're form headings.
  - `Map<String, List<int>> findAppendices(pages, int pageCount)`:
    - `'Appendix 4'` → its pages, from the first line matching `^APPENDIX\s*(\d+)` to the page before the next appendix starts, or the end of the book.
  - `class Caption { final String id; final String title; final List<int> pages; }`
  - `Map<String, Caption> findCaptions(pages, {required String kind})`:
    - Matches `^(TABLE|Table)\s*([0-9]+[A-Z0-9]*(?:\.[0-9A-Z]+)*)` or `^(Fig\.?|Figure|\[Figure:)\s*(…)`.
    - Ids look like `'Table 41.6'` and `'Fig 702.1'`.
    - The title is the rest of the line without leading `-–—:.` and spaces, and without a trailing `]`. The first non-empty title wins.
    - Pages are listed once each.
  - `class Regulation { final String number; final String title; final List<int> pages; final List<String> lines; final String? amendment; }`
  - `List<Regulation> splitRegulations(Map<int, List<String>> pages, {Set<int> stopPages = const {}})`:
    - Candidates are lines where `regAtStart` isn't null.
    - Keep the longest strictly increasing run under `compareRegs`, using the patience method with "first tail ≥ x" and predecessor links. That keeps the later of two equal candidates.
    - Text runs to the next kept heading, stopping before any page in `stopPages`.

- [ ] **Step 1: Failing tests** (made-up text):
  - Markers:
    - `'finds where each part starts, skipping the contents'`
    - `'ignores form headings like PART 1:'`
    - `'gives each appendix its pages up to the next'`
    - `'normalises table and figure ids'`, including `TABLE41.6-` and `[Figure: Fig 702.1 — Pool zones]`
    - `'a table on two pages lists both'`
  - Split:
    - `'splits regulations at their headings, across pages'`
    - `'drops numbers that break the order'`
    - `'keeps the real heading when the line before starts with the same number'`
    - `'ignores an index at the back'`: body 411.1, 411.2 and 722.1, then a last page `['411.1 Index entry', '411.2 Index entry']`, with `stopPages: {last}`. The result is exactly the three body regs, and 722.1 doesn't include the last page.
    - `'stops at the start of a part or appendix'`
- [ ] **Step 2: Run.** Expected: FAIL to compile.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run.** Expected: PASS.
- [ ] **Step 5: Commit** `feat: find markers and split into regulations`.

### Task 9: Amendment 3, rendering, the `index_book` command, and notes

**Files:**
- Create: `lib/src/amendment.dart`, `lib/src/render.dart`, `bin/index_book.dart`
- Test: `test/amendment_test.dart`, `test/render_test.dart`, `test/index_cli_test.dart`
- Modify: `AGENTS.md`:
  - Layout gets `packages/reference_books/`.
  - Commands get `combine`, `compare_numbers`, `report` and `index_book`.
  - Rules get: "Reference books and everything made from them stay in `reference-materials/` and are never committed. Questions follow the checked text."

**Interfaces:**
- Produces:
  - `class Amendment { final String label; final List<Regulation> regs; final List<String> definitions; }`
  - `Amendment readAmendment(Map<int, List<String>> pages, String label)`:
    - Regs come from `splitRegulations` over the amendment's pages before the first page with a line `INDEX`, each with `amendment: label`. Lines that are only a page number (digits alone) are dropped.
    - `definitions` are the non-empty lines after a line `DEFINITIONS` and before the next `CHAPTER`/`PART` line.
  - `List<Regulation> applyAmendment(List<Regulation> regs, Amendment a)`: replaces a regulation with the same number, or inserts it in `compareRegs` order.
  - `Map<String, String> renderBook({…})`: returns file name → content, every file ending with `\n`.
    - **Chapter files:**
      - Header `# Chapter 41` or `# Section 701`.
      - Each reg: a blank line, then `## <number> <title>  (page N)` or `(pages N–M)`, with `  (A3:2024)` added when amended, then its lines.
      - With an empty title there's no space before the two spaces.
    - **`part-2-definitions.md`:** `# Part 2 Definitions`, then `## Page N` and the page lines for every page from part 2 to the page before part 3, then `## Amendment 3:2024` with its definitions.
    - **`index.json`:** `JsonEncoder.withIndent('  ')` of:
      - `book`, `pages`
      - `regs` (`number → {title, pages, file, amendment?}`)
      - `tables`, `figures` (`id → {title, pages}`)
      - `appendices` (`name → {pages}`)
      - `checked` (pages proof-read, numbers checked, mismatches settled, counted from the files in `<name>.checked/`)
  - Command `index_book <folder> "<name>" [--amendment "<book>"]`:
    - Reads `<name>.checked/`. The amendment is read with `text_layer.sh` output in `<book>.textlayer/`.
    - Deletes only `*.md` and `index.json` in `<name>.regs/`, then writes the new files.
    - Prints the counts and the output path.
    - Exits 64 on wrong usage, 1 when nothing is found.
    - Stop pages are every part start and every appendix start.

- [ ] **Step 1: Failing tests**
  - Amendment:
    - `'adds an amendment regulation in number order, marked'`
    - `'replaces a regulation with the same number'`
    - `'reads the new definitions'`
    - `'leaves out the index page and bare page numbers'`
  - Render:
    - `'puts each regulation in its chapter file'`, with exact heading lines including the pages range and `(A3:2024)`
    - `'writes the definitions pages and the amendment definitions'`
    - `'indexes regs, tables, figures and appendices'`
  - CLI:
    - `'indexes a made-up book'`
    - `'a second run removes chapter files no longer made, and nothing else'`: a stray `99.md` is removed and `keep.txt` stays.
    - `'says how to use it'`: exit 64.
- [ ] **Step 2: Run.** Expected: FAIL to compile.
- [ ] **Step 3: Implement**, and update `AGENTS.md`.
- [ ] **Step 4: Run** `dart test; dart analyze`. Expected: PASS.
- [ ] **Step 5: Real run.**
  - Run `text_layer.sh` for the amendment, then:

```powershell
dart run reference_books:index_book ../../reference-materials "BS 7671" --amendment "bs 7671 2018 amendment 3 2024"
```

  - Spot-check:
    - 411.3.2.2 is in `41.md` on page 65.
    - 530.3.201 is in `53.md`, marked `(A3:2024)`.
    - `Table 4D1A` is on page 452.
    - `Appendix 4` starts on page 424.
    - `part-2-definitions.md` covers about pages 30–50 and has the two A3 definitions.
    - `git status` shows nothing from `reference-materials`.
- [ ] **Step 6: Commit** `feat: amendment 3, Markdown and index; notes in AGENTS.md`.
