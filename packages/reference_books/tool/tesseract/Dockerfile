# Tesseract OCR, built only from Debian's own signed packages.
#
#   docker build -t lectrical-tesseract packages/reference_books/tool/tesseract
FROM debian:trixie
RUN apt-get update \
 && apt-get install -y --no-install-recommends tesseract-ocr tesseract-ocr-eng poppler-utils netpbm \
 && rm -rf /var/lib/apt/lists/*
WORKDIR /work
