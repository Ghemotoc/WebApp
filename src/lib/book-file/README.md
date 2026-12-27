# book-file

Turns a book into an EPUB or a PDF in the reader's browser (story S1-E5-31). Nothing here knows
about classics, screens or the database: the caller brings the facts, the words and the chapters.
Today's only caller is `src/features/classic-download`.

- `bookFileTypes.ts`: the shapes everything here shares.
- `planBookFile.ts`: decides the pages once, for both kinds of file: cover, title, publisher's
  page, contents, chapters, last page.
- `chapterToBlocks.ts`: a chapter's text as simple blocks (headings, lines of a poem, a play).
- `bookFileToEpub.ts`: the plan as an EPUB. `pdf/bookFileToPdf.ts`: the same plan as a PDF.
- `makeBookFile.ts`: what callers use. It starts `bookFileWorker.ts`, so a long book never freezes
  the page, and ends the worker when the reader stops.
- `bookFileExample.ts`: a made-up book for the tests.

## The PDF

- `pdf/pdfFonts.ts` picks a font for each script. The files are in `pdf/fonts`, with their licence
  (`OFL.txt`); one is loaded only when a book needs it.
- `pdf/letterCoverage.json` says which letters each font can draw. Run `npm run fonts:letters`
  after adding or changing a font.
- `pdf/planForPdf.ts` says no when a letter has no font or the book is too long, with the reason,
  so the reader is offered the EPUB. The limits come from measured times and stand in that file.

Three rules to keep: never half a book, no web address is ever loaded while a file is made, and
nothing about the reader or the day goes into the file.
