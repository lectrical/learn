#!/bin/sh
# Reads every page of a scanned PDF with Tesseract and saves one UTF-8 text file per
# page: <out>/page-NNN.txt. Runs inside the lectrical-tesseract container (see
# tesseract/Dockerfile):
#
#   docker run --rm -v "<reference-materials>:/ref" -v "<this tool folder>:/tool:ro" lectrical-tesseract \
#     sh /tool/ocr_tesseract.sh "/ref/<book>.pdf" "/ref/<book>.tesseract" 300 "/ref/<book>.text/turned.txt" [from] [to]
#
# Pages that already have a non-empty file are skipped. Pages listed in the optional
# turned list (made by ocr_windows.ps1; pass "" for none) are printed sideways, so they
# are turned a quarter clockwise before reading.
set -eu
pdf="$1"; out="$2"; dpi="$3"; turned="${4:-}"
from="${5:-1}"; to="${6:-$(pdfinfo "$pdf" | sed -n 's/^Pages: *//p')}"
mkdir -p "$out"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

read_pages=0
for page in $(seq "$from" "$to"); do
  name=$(printf 'page-%03d' "$page")
  [ -s "$out/$name.txt" ] && continue
  pdftoppm -f "$page" -l "$page" -r "$dpi" -gray -singlefile "$pdf" "$work/page"
  picture="$work/page.pgm"
  if [ -n "$turned" ] && grep -qx "$page" "$turned"; then
    pamflip -cw "$picture" > "$work/turned.pgm"
    picture="$work/turned.pgm"
  fi
  tesseract "$picture" "$out/$name" -l eng --dpi "$dpi" 2>/dev/null
  rm -f "$work"/*.pgm
  read_pages=$((read_pages + 1))
done
echo "pages: $read_pages"
