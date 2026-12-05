# Reference book, reg by reg — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** One command turns a book's page-by-page text copies into one Markdown file per chapter plus `index.json`.

**Architecture:** A new pure Dart package, `packages/reference_books/`. Small pure functions each do one job: read pages, find markers (parts, appendices, captions), split regulations, render files. A thin CLI wires them together. The OCR scripts that make the text copies are committed in `tool/` beside it.

**Tech Stack:** Dart 3.14 (`C:/dev/flutter/bin/dart.bat`), `args`, `path`, `test`, `lints`. Windows PowerShell 5.1 for Windows OCR. Docker (Debian trixie) for Tesseract. Poppler `pdftoppm`.

**Spec:** `docs/superpowers/specs/2026-12-05-reference-book-index-design.md`

## Global Constraints

- **Copyright:** never commit the book, its text, or anything taken from it. All test text is made up. Output goes only in `<book>.regs/`, inside the git-ignored `reference-materials/`.
- **UK English** in names, comments, messages, docs and commit messages.
- Keep the code plain and readable: no code generation. Format by hand to 120 columns, not with `dart format`.
- Write the failing test first, then the code. The PowerShell and Docker tools in Task 1 are exempt: they're checked by running them.
- Page numbers are the PDF's own page numbers, as `pdftoppm -f N` uses them.
- Text copies live in `<folder>/<book>.textlayer/`, `<book>.text/` (Windows OCR) and `<book>.tesseract/`, one `page-NNN.txt` per page.
- Commits end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Review Focus

1. **A wrapped line that starts with the next reg's number**, just before that reg's real heading. The later line, the real heading, is kept. This is tested in Task 5.
2. **The book's index pages at the back**, which list reg numbers at line starts. They add no regulations and don't swallow anything. Tested in Task 5.
3. **The last regulation before Part 2, an appendix or Part 8**: its text stops at the page where that part starts. Tested in Task 5.
4. **A page with only a Tesseract copy, or no copy at all**, and gaps in page numbers. Reading carries on, and missing pages are counted. Tested in Task 3.
5. **Running the command twice after a chapter disappears**: no stale `.md` files are left, and nothing outside `<book>.regs/` is touched. Tested in Task 7.

---

### Task 1: Commit the OCR tools and make the Windows copies UTF-8

The Windows OCR copies were written through the console code page, which damaged `°`, `Ω` and curly quotes and left 51 pages not valid UTF-8. Fix the script so it writes UTF-8 itself, commit it, and run it again.

**Files:**
- Create: `packages/reference_books/tool/ocr_windows.ps1`
- Create: `packages/reference_books/tool/tesseract/Dockerfile`
- Create: `packages/reference_books/tool/README.md`

**Interfaces:**
- Produces: `<book>.text/page-NNN.txt` in UTF-8 without a byte order mark, with `\n` line endings, for every page.

- [ ] **Step 1: Write `ocr_windows.ps1`, for Windows PowerShell 5.1.**
  - Parameters: `-Pdf <path> -Out <folder> -Poppler <bin folder> [-Dpi 150] [-From 1] [-To <last page>]`.
  - For each page:
    - Skip the page if `page-NNN.txt` already exists and isn't empty.
    - Render the page with `pdftoppm -f N -l N -r Dpi -png -singlefile` into a temporary folder, then OCR it with `Windows.Media.Ocr`, using the same WinRT calls as the scratchpad `ocr_page.ps1`.
    - If the result has fewer than 10 words, turn the image 90° clockwise with `System.Drawing` `RotateFlip(Rotate90FlipNone)`, OCR it again, and keep the version with more words.
    - Write the file with `[IO.File]::WriteAllText(path, (lines -join "`n") + "`n", (New-Object Text.UTF8Encoding $false))`.
    - Delete the image.
  - At the end, print: `pages: N, turned: N, near-empty: N`.
- [ ] **Step 2: Write the Tesseract tool.**
  - `tesseract/Dockerfile` is the image already used: `FROM debian:trixie`, plus `tesseract-ocr tesseract-ocr-eng poppler-utils` with no recommends.
  - `README.md` gives the build command, the run loop (`pdftoppm -r 300 -gray` then `tesseract … -l eng`), the Windows OCR command, `pdftotext` for the text layer (pages with 20 words or fewer are dropped), and the copyright rule.
- [ ] **Step 3: Rerun Windows OCR for both books** into new folders, then swap them in. Run it in the background, about 25 minutes per book:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File packages/reference_books/tool/ocr_windows.ps1 -Pdf "reference-materials/BS 7671 2018 + 2022.pdf" -Out "reference-materials/BS 7671 2018 + 2022.text.new" -Poppler "<poppler bin>"
```

Use `-Dpi 82` for `BS 7671 2018 amd 2.pdf`.

Expected: about 53 pages turned for the + 2022 book and 0–1 for amd 2. Then replace `<book>.text` with `<book>.text.new`.

- [ ] **Step 4: Verify the encoding.** A Python check over both `.text` folders.

Expected: 0 files that aren't UTF-8, 0 with a BOM, 0 with `\r`, and `°` found on more than 50 pages of the + 2022 book.

- [ ] **Step 5: Commit**

```bash
git add packages/reference_books/tool
git commit -m "feat: commit the OCR tools; Windows OCR now writes UTF-8"
```

### Task 2: Package, reg numbers and CI

**Files:**
- Create: `packages/reference_books/pubspec.yaml` (`name: reference_books`, `publish_to: none`, sdk `^3.9.0`, `executables: index_book:`, deps `args: ^2.7.0`, `path: ^1.9.1`, dev `lints: ^6.1.0`, `test: ^1.33.0`)
- Create: `packages/reference_books/analysis_options.yaml` (`include: package:lints/recommended.yaml`)
- Create: `packages/reference_books/lib/reference_books.dart` (exports every `src/` file)
- Create: `packages/reference_books/lib/src/reg_number.dart`
- Test: `packages/reference_books/test/reg_number_test.dart`
- Modify: `.github/workflows/tests.yml`: before "Analyse", add `dart pub get` in `packages/reference_books`; after "Bank format tests", add "Reference books analyse" (`dart analyze`) and "Reference books tests" (`dart test`), one command per step.
- Modify: `.github/dependabot.yml`: add `- /packages/reference_books` under the pub `directories`.

**Interfaces:**
- Produces:
  - `String? regAtStart(String line)`: the reg number when the line, after leading spaces, starts with three digits and then 1–4 groups of `.digits`, followed by whitespace or the end of the line. Otherwise `null`.
  - `int compareRegs(String a, String b)`: compares number by number; a shorter prefix comes first.
  - `String chapterFile(String reg)`: `'701.md'` when the first digit is 7, otherwise the first two digits plus `'.md'`.

- [ ] **Step 1: Write the failing tests**

```dart
test('reads a reg number at the start of a line', () {
  expect(regAtStart('411.3.2.2 Some heading'), '411.3.2.2');
  expect(regAtStart('  701.411.3.3'), '701.411.3.3');
  expect(regAtStart('722.531.3.101 Text'), '722.531.3.101');
});
test('ignores what is not a reg number at the start', () {
  for (final s in ['411 Chapter', 'see 411.3.2', '4113.2', '411.3.2x', '41.1 Table', '']) {
    expect(regAtStart(s), isNull, reason: s);
  }
});
test('orders reg numbers number by number', () {
  expect(compareRegs('411.3.2.9', '411.3.2.10'), lessThan(0));
  expect(compareRegs('411.3', '411.3.1'), lessThan(0));
  expect(compareRegs('701.1', '522.6'), greaterThan(0));
  expect(compareRegs('411.3.1', '411.3.1'), 0);
});
test('names the file for a reg', () {
  expect(chapterFile('411.3.2.2'), '41.md');
  expect(chapterFile('132.1'), '13.md');
  expect(chapterFile('701.411.3.3'), '701.md');
  expect(chapterFile('826.1.1'), '82.md');
});
```

- [ ] **Step 2: Run** `cd packages/reference_books; dart pub get; dart test test/reg_number_test.dart`. Expected: FAIL to compile, because `regAtStart` isn't defined.
- [ ] **Step 3: Implement** `reg_number.dart`, the pubspec, analysis options, the exports, and the CI and Dependabot changes.
- [ ] **Step 4: Run** `dart test` and `dart analyze`. Expected: all pass, no issues.
- [ ] **Step 5: Commit** `feat: reference_books package with reg numbers`.

### Task 3: Reading the pages

**Files:**
- Create: `packages/reference_books/lib/src/book_pages.dart`
- Test: `packages/reference_books/test/book_pages_test.dart`. Each test writes made-up copies into a temp folder and removes it with `addTearDown`.

**Interfaces:**
- Produces:
  - `class BookPage { final int number; final String source; final List<String> lines; final List<String> allLines; }`
    - `source` is `'textlayer'`, `'windows'`, `'tesseract'` or `'none'`.
    - `lines` is the chosen copy.
    - `allLines` is every copy's lines, used to find markers.
  - `class Book { final String name; final List<BookPage> pages; }` Pages are in page order, one for every number from 1 to the highest page seen, so gaps become `'none'` pages.
  - `Book readBook(String folder, String name)` throws `StateError('No text copies found for <name>')` when none of the three folders exists.
- Reading rules:
  - Files are read as UTF-8 with `allowMalformed: true`; `\r` is removed and lines are trimmed at the right.
  - Word count means whitespace-separated words.
  - Choose the text layer if it has 20 or more words. Otherwise choose Windows if it has 20 or more words. Otherwise choose whichever of Windows and Tesseract has more words (Windows on a tie), or `'none'` if neither has a file.

- [ ] **Step 1: Write the failing tests**
  - `'prefers the text layer, then Windows, then Tesseract'`: three pages with different copies; check `source` for each.
  - `'falls back to Tesseract when Windows has next to nothing'`
  - `'keeps every copy for finding headings'`: `allLines` holds lines from all three copies.
  - `'fills page gaps with empty pages'`: files for pages 1 and 3 only; `pages.length == 3` and `pages[1].source == 'none'`.
  - `'reads damaged UTF-8 and Windows line endings'`: bytes `[0x31,0x0D,0x0A,0xFF]` give no exception, and no line contains `\r`.
  - `'says when no copies exist'`: expects `throwsStateError`.
- [ ] **Step 2: Run** `dart test test/book_pages_test.dart`. Expected: FAIL, because `readBook` isn't defined.
- [ ] **Step 3: Implement** `book_pages.dart`.
- [ ] **Step 4: Run** `dart test`. Expected: PASS.
- [ ] **Step 5: Commit** `feat: read a book's text copies page by page`.

### Task 4: Parts, appendices, tables and figures

**Files:**
- Create: `packages/reference_books/lib/src/markers.dart`
- Test: `packages/reference_books/test/markers_test.dart`

**Interfaces:**
- Consumes: `Book`, `BookPage.allLines`.
- Produces:
  - `Map<int, int> findParts(Book book)`: part number → the first page from page 15 on (pages before 15 are contents) where a line matches `^PART\s*(\d+)\s*$` or `^PART\s*(\d+)\s+[-–—]`. Ignore `PART 1:`-style lines, which are form headings in appendices.
  - `Map<String, List<int>> findAppendices(Book book)`: `'Appendix 4'` → `[first, …, last]` pages. Each appendix starts at the first page with a line matching `^APPENDIX\s*(\d+)` and runs to the page before the next appendix start (sorted by page), or to the last page of the book.
  - `class Caption { final String id; final String title; final List<int> pages; }`
  - `Map<String, Caption> findCaptions(Book book, {required String kind})`, where `kind` is `'table'` or `'figure'`:
    - Lines match `^(TABLE|Table)\s*([0-9]+[A-Z0-9]*(?:\.[0-9A-Z]+)*)` or `^(Fig\.?|Figure)\s*(…same…)`.
    - The id is normalised to `'Table 41.6'` or `'Fig 702.1'`.
    - The title is the rest of the line with leading `-–—:.` and spaces removed. The first non-empty title wins.
    - Every page where it appears is listed once, in order.

- [ ] **Step 1: Write the failing tests**, using made-up pages:
  - `'finds where each part starts, skipping the contents'`: `PART 2` on page 4 and page 30 gives `{2: 30}`.
  - `'ignores form headings like PART 1:'`
  - `'gives each appendix its pages up to the next'`: Appendix 1 starts on page 40 and Appendix 2 on page 43 in a 45-page book, giving `[40,41,42]` and `[43,44,45]`.
  - `'normalises table and figure ids'`: `'TABLE41.6- Made-up title'` gives `'Table 41.6'` with title `'Made-up title'`; `'Fig 702.1 — Pool zones'` gives `'Fig 702.1'`; `'TABLE 4D1A - Cables'` gives `'Table 4D1A'`.
  - `'a table on two pages lists both'`
  - `'finds headings that are only in another copy'`: the marker is in Windows `allLines` only.
- [ ] **Step 2: Run** `dart test test/markers_test.dart`. Expected: FAIL to compile.
- [ ] **Step 3: Implement** `markers.dart`.
- [ ] **Step 4: Run** `dart test`. Expected: PASS.
- [ ] **Step 5: Commit** `feat: find parts, appendices, tables and figures`.

### Task 5: Splitting into regulations

**Files:**
- Create: `packages/reference_books/lib/src/split.dart`
- Test: `packages/reference_books/test/split_test.dart`

**Interfaces:**
- Consumes: `regAtStart`, `compareRegs`, `Book`, and the start pages from `findParts` and `findAppendices`.
- Produces:
  - `class Regulation { final String number; final String title; final List<int> pages; final List<String> lines; }`
    - `title` is the rest of the heading line, trimmed. It may be empty.
    - `lines` are the lines after the heading.
  - `List<Regulation> splitRegulations(Book book, {Set<int> stopPages = const {}})`
- Rules:
  - **Candidates:** every line of every page's `lines` (the chosen copy) where `regAtStart` isn't null, in page and line order.
  - **Which to keep:** the longest strictly increasing run under `compareRegs`. Use the patience method: for each candidate, find the first tail that is ≥ it, replace that tail, and keep predecessor links. Rebuild the run from the last tail. This keeps the **later** of two equal candidates.
  - **Text:** a regulation's text runs from its heading to the next kept heading. It stops before any page in `stopPages` (the start pages of parts and appendices), and before the end of the book.
  - **Pages:** `pages` lists every page its heading and text touch.

- [ ] **Step 1: Write the failing tests** (made-up text):
  - `'splits regulations at their headings, across pages'`
    - Page 1: `['411.1 First', 'a', '411.2 Second', 'b']`
    - Page 2: `['c', '411.3 Third']`
    - Expect 411.2 to have lines `['b','c']` and pages `[1,2]`, and 411.3 to be on page `[2]`.
  - `'drops numbers that break the order'`: a line `'132.1 is referred to'` between 411.2 and 411.3 is not a regulation and stays in 411.2's text.
  - `'keeps the real heading when the line before starts with the same number'`: page lines `['411.1 A', '411.2 applies as well', '411.2 Real heading', 'x']` give 411.2 with title `'Real heading'`.
  - `'ignores an index at the back'`: body regs 411.1, 411.2 and 722.1, then a last page `['411.1 Index entry', '411.2 Index entry']`, with `stopPages: {last page}`. The result is exactly 411.1, 411.2 and 722.1, with titles from the body, and 722.1's pages don't include the last page.
  - `'stops at the start of a part or appendix'`: `stopPages: {3}` means the regulation on page 2 doesn't take page 3's lines.
- [ ] **Step 2: Run** `dart test test/split_test.dart`. Expected: FAIL to compile.
- [ ] **Step 3: Implement** `split.dart`.
- [ ] **Step 4: Run** `dart test`. Expected: PASS.
- [ ] **Step 5: Commit** `feat: split a book into regulations`.

### Task 6: Rendering the Markdown and index

**Files:**
- Create: `packages/reference_books/lib/src/render.dart`
- Test: `packages/reference_books/test/render_test.dart`

**Interfaces:**
- Consumes: `Book`, `Regulation`, `Caption`, `chapterFile`, `findParts` and `findAppendices` results.
- Produces: `Map<String, String> renderBook({required Book book, required List<Regulation> regs, required Map<int, int> parts, required Map<String, List<int>> appendices, required Map<String, Caption> tables, required Map<String, Caption> figures})`. It returns file name → content, every file ends with `\n`, and nothing is written to disk.
- File formats:
  - **Chapter file:**
    - First line: `# Chapter 41`, or `# Section 701` for 7xx.
    - Each reg, in order: a blank line, then `## <number> <title>  (page N)` or `(pages N–M)` using an en dash, then its lines. When the title is empty there's no trailing space before the two spaces.
  - **`part-2-definitions.md`:** written only when `parts` has 2 and 3. It starts `# Part 2 Definitions`, then for each page from part 2's start to the page before part 3's start: a blank line, `## Page N`, and that page's `lines`.
  - **`index.json`:** `JsonEncoder.withIndent('  ')` of
    - `book`, `pages` (count)
    - `sources` (`{'textlayer': n, 'windows': n, 'tesseract': n, 'none': n}`)
    - `regs` (`number → {title, pages, file}`, in book order)
    - `tables` and `figures` (`id → {title, pages}`)
    - `appendices` (`name → {pages}`)

- [ ] **Step 1: Write the failing tests**
  - `'puts each regulation in its chapter file'`: 411.1 and 412.1 go in `41.md`, and 701.1 goes in `701.md`. Check the exact heading lines `'## 411.1 First  (page 1)'` and `'## 412.1  (pages 2–3)'`.
  - `'writes the definitions pages'`
  - `'leaves out the definitions file when the parts are not found'`
  - `'indexes regs, tables, figures and appendices'`: `jsonDecode` the index and check one of each, plus `sources`.
- [ ] **Step 2: Run** `dart test test/render_test.dart`. Expected: FAIL to compile.
- [ ] **Step 3: Implement** `render.dart`.
- [ ] **Step 4: Run** `dart test`. Expected: PASS.
- [ ] **Step 5: Commit** `feat: render regulations as Markdown with an index`.

### Task 7: The command, a real run, and the notes

**Files:**
- Create: `packages/reference_books/bin/index_book.dart`
- Test: `packages/reference_books/test/cli_test.dart`, using `Process.run('dart', ['run', 'bin/index_book.dart', …], runInShell: true)` as `bank_format`'s `cli_test.dart` does.
- Modify: `AGENTS.md`: add `packages/reference_books/` to Layout, the command to Commands, and one line under Rules: the book and anything made from it stay in `reference-materials/` and are never committed.

**Interfaces:**
- Consumes: everything above.
- Produces: `dart run reference_books:index_book <folder> "<book name>"`
  - Writes `<folder>/<book>.regs/`. Before writing, it deletes that folder's existing `*.md` files and `index.json`, and nothing else.
  - Prints `<n> regulations, <n> tables, <n> figures, <n> appendices`, then `pages: <n> text layer, <n> Windows, <n> Tesseract, <n> none`, then `written to <path>`.
  - Exit codes: 64 for wrong usage, 1 when there are no copies, 0 otherwise.
  - Stop pages: every page in `findParts` plus every appendix's first page.

- [ ] **Step 1: Write the failing tests**
  - `'indexes a made-up book'`: exit 0, the summary line, `41.md` and `index.json` exist.
  - `'a second run removes chapter files that are no longer made'`: put a stray `99.md` in `.regs` with a file `keep.txt` beside it. After the run, `99.md` is gone and `keep.txt` is still there.
  - `'says how to use it'`: no arguments gives exit 64.
  - `'says when there are no copies'`: exit 1.
- [ ] **Step 2: Run** `dart test test/cli_test.dart`. Expected: FAIL.
- [ ] **Step 3: Implement** `bin/index_book.dart` and update `AGENTS.md`.
- [ ] **Step 4: Run** `dart test; dart analyze`. Expected: PASS, no issues.
- [ ] **Step 5: Real run.** Run this, then spot-check:

```powershell
dart run reference_books:index_book ../../reference-materials "BS 7671 2018 + 2022"
```

  - Expect over 1,800 regulations.
  - 411.3.2.2 is on page 65, in `41.md`.
  - `Table 4D1A` is on page 452.
  - `Appendix 4` starts on page 424.
  - `part-2-definitions.md` covers about pages 30–50.
  - Nothing new shows in `git status`.
  - Then run it for `BS 7671 2018 amd 2` too.
- [ ] **Step 6: Commit** `feat: index_book command; notes in AGENTS.md`.
