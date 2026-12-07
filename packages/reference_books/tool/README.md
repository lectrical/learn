# Reading the reference books

These tools turn a book's PDF into text, one file per page, so the `reference_books`
commands can compare the readings. Run them from the repo root. The PDFs and every file
made from them stay in `reference-materials/`, which git ignores.

**BS 7671 is copyrighted. Never commit a PDF, a page picture, or any text taken from one.**

## The readings

| Folder | Made by | How |
|---|---|---|
| `<book>.textlayer/` | The PDF's own text, where it has any | `text_layer.sh` |
| `<book>.text/` | Windows' own OCR | `ocr_windows.ps1` |
| `<book>.tesseract/` | Tesseract, in Docker | `ocr_tesseract.sh` |

Resolution used for each book:

| Book | Windows OCR | Tesseract |
|---|---|---|
| `BS 7671 2018 + 2022` (150 ppi scans) | 150 dpi | 300 dpi |
| `BS 7671 2018 amd 2` (41 ppi scans) | 82 dpi | 164 dpi |
| `bs 7671 2018 amendment 3 2024` (digital text) | not needed | not needed |

## Windows OCR

Needs Poppler (`winget install oschwartz10612.Poppler`) and Windows PowerShell 5.1.
Takes about 25 minutes for 600 pages. Sideways pages are turned and listed in
`turned.txt`.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File packages/reference_books/tool/ocr_windows.ps1 -Pdf "reference-materials/BS 7671 2018 + 2022.pdf" -Out "reference-materials/BS 7671 2018 + 2022.text" -Poppler "<Poppler's Library\bin folder>" -Dpi 150
```

## Tesseract

Built only from Debian's signed packages. Run Windows OCR first, so its `turned.txt`
can tell Tesseract which pages are sideways.

```powershell
docker build -t lectrical-tesseract packages/reference_books/tool/tesseract
```

```powershell
docker run --rm -v "${PWD}/reference-materials:/ref" -v "${PWD}/packages/reference_books/tool:/tool:ro" lectrical-tesseract sh /tool/ocr_tesseract.sh "/ref/BS 7671 2018 + 2022.pdf" "/ref/BS 7671 2018 + 2022.tesseract" 300 "/ref/BS 7671 2018 + 2022.text/turned.txt"
```

## Text layer

```powershell
docker run --rm -v "${PWD}/reference-materials:/ref" -v "${PWD}/packages/reference_books/tool:/tool:ro" lectrical-tesseract sh /tool/text_layer.sh "/ref/BS 7671 2018 + 2022.pdf" "/ref/BS 7671 2018 + 2022.textlayer"
```

All three skip pages that already have a file, so a stopped run can be started again.

## After the readings

From `packages/reference_books`, with the book's files in `../../reference-materials`:

1. `dart run reference_books:combine` makes `<name>.combined/`: each page from all the readings, with
   a list of doubts.
2. Helpers proof-read each page against its picture into `<name>.checked/page-NNN.md`
   (`proofread-brief.md`), and separately read only its numbers into `<name>.numbers/`
   (`numbers-brief.md`). The number reader never sees the proof-read.
3. `dart run reference_books:compare_numbers ../../reference-materials "<name>"` writes a
   `page-NNN.mismatches.txt` for every page.
4. Helpers settle every page with mismatches, or with flagged items, from its picture
   (`settle-brief.md`), and write a `page-NNN.settled.txt`.
5. `dart run reference_books:report ../../reference-materials "<name>"` should say 0 pages still to
   settle.
6. `dart run reference_books:index_book ../../reference-materials "<name>" --amendment "<book>"`
   splits the book into regulations in `<name>.regs/`. Run `text_layer.sh` for the amendment first.

Pages are worked in batches of 10, one helper of each kind at a time: more at once uses up the
usage limit in minutes. Nothing made from a book is ever committed.
