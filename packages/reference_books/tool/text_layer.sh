#!/bin/sh
# Saves the text a PDF already holds (its text layer), one UTF-8 file per page:
# <out>/page-NNN.txt. Pages with 20 words or fewer are left out: on a scanned book
# they are blank or hold only a page number. Needs Poppler's pdfinfo and pdftotext
# (installed on Windows, or inside the lectrical-tesseract container):
#
#   sh text_layer.sh "<book>.pdf" "<book>.textlayer"
set -eu
pdf="$1"; out="$2"
pages=$(pdfinfo "$pdf" | sed -n 's/^Pages: *//p' | tr -d '\r')
mkdir -p "$out"
kept=0
for page in $(seq 1 "$pages"); do
  file="$out/$(printf 'page-%03d' "$page").txt"
  pdftotext -enc UTF-8 -f "$page" -l "$page" "$pdf" "$file"
  if [ "$(wc -w < "$file")" -le 20 ]; then rm "$file"; else kept=$((kept + 1)); fi
done
echo "pages with text: $kept of $pages"
