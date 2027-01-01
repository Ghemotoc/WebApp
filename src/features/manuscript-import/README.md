# Importing a manuscript

A writer brings a whole manuscript (.docx, .txt or .md) into a story, and each chapter becomes a draft (S1-E3-31, boards D24 to D28). The file is read in the browser and never uploaded: only the chapters the writer keeps are saved.

**How it travels:** `ImportManuscriptPage` (`/write/s/:storySlug/import`) → `useManuscriptImport` (which of the three steps is open) → `useManuscriptFile` → `lib/readManuscript.ts` → the worker `lib/manuscriptWorker.ts` → `lib/manuscriptSections.ts` → `lib/findChapters.ts` → `useReview` (the list) → `useSaveChapters` → `api/importChapter.ts` → `import_chapter()`.

- **Ways in:** `components/ImportLink.tsx` on the Chapters page, and `components/CreateAndImportButton.tsx` on the last step of a new story, which makes the story without a first chapter.
- **Reading the file:** `lib/readWordFile.ts` (mammoth) and `lib/textFile.ts`, always in the worker, with the limits of `lib/importLimits.ts`. Markdown and plain text become editor blocks there too (`lib/textSections.ts`), so a file of a strange shape never stops the page; a Word file's HTML needs a page and is cut in `lib/manuscriptSections.ts`. `lib/hiddenWordText.ts` takes out words that the file hides, in the text and the notes. The file comes from a stranger, so nothing it holds is shown as HTML: a chapter is saved as the same Markdown subset as the editor. `lib/unpackWordFile.ts` stops a file that unpacks to too much. The code loads only once a file is chosen.
- **Scene breaks:** `lib/drawnLines.ts` keeps a line drawn across the page as "* * *".
- **Finding the chapters:** `lib/findChapters.ts`. Headings first; without them, lines such as "Chapter 3". The words for "chapter", "prologue" and so on are in `lib/chapterWords.json`, by language: a new site language needs its words there.
- **The list:** `lib/reviewChapters.ts` and `lib/splitChapter.ts` are plain functions (rename, join, split, leave out, put back). `hooks/useRowFocus.ts` puts the focus back after each change.
- **Saving:** one chapter at a time. Every chapter has its own ID before the first save, and `import_chapter()` answers "already there" for an ID it knows, so "Save the rest" never makes a double. `lib/importedState.ts` tells the Chapters page how many came in (`components/ImportDoneNotice.tsx`).
- **Words:** `manuscriptImport.json` in ten languages, through `registerManuscriptImportTranslations.ts`. The website only: the apps don't import.
- **Workers and "&eacute;":** the Markdown reader looks such names up with a package that needs a page. `server/worker-named-characters.ts` gives workers the form without one.
- **Tests:** the `.test.ts` files in `lib/`, database test 730 and `e2e/import-manuscript.spec.ts`.
