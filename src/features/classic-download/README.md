# classic-download

A reader downloads a classic as an EPUB or a PDF, the whole book or one chapter (story S1-E5-31,
boards B29, B29b and B29c). Only for classics: a member's story never has this button. Writers
download their own stories in `src/features/data-export`.

The button shows only when `classic_download()` in the database says yes for this book and this
reader. When it says no there is no button and no word about it.

- `api/classicDownload.ts`: asks the database, which also gives the facts for the publisher's page.
- `hooks/useClassicDownload.ts`: whether there is a button. `hooks/useClassicDownloadRun.ts`: makes
  one file and follows where it is; Stop and closing the dialog save nothing.
- `components/ClassicDownloadButton.tsx` opens `ClassicDownloadDialog.tsx`, which shows one step at
  a time: `ClassicDownloadChoices`, `ClassicDownloadProgress`, `ClassicDownloadOutcome`.
- `lib/downloadClassic.ts`: the whole way from the chapters to the finished file. It loads after a
  press on Download, with `readChapters.ts`, `bookCover.ts` and `bookFileWords.ts`.
- `lib/sourceSite.ts`: the site's name after the source's title ("Les Orages, Wikisource"). A new source
  in the table `classic_download_sources` gets its name here too.
- `lib/classicBook.ts`: the small rules the button needs (which classics, which languages have no
  PDF, the file's name).
- `classicFixtures.ts`: made-up books for the tests.
- `lib/bookFileCases.test.ts`: books that must give the same file here and in the apps (S1-E16-32). When
  a file changes on purpose, change `ui/bookfile/` in the apps too; the test says how.

The pages of the file and the EPUB and PDF makers are in `src/lib/book-file`.

Three rules to keep:

1. A download is not a read: never call `record_chapter_read()` here.
2. Nothing about the reader goes into the file, a log or a count (PRIVACY, 27 Dec 2026).
3. The `file` texts in `classicDownload.json` are LEGAL's words.
