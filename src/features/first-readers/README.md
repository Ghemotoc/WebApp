# First readers

A writer shares a draft chapter with up to five people before it is published, and they answer three questions (story S1-E3-24; Robert, 28 Dec 2026; boards D21 to D21e by Sasha). Everything sits behind the `first_readers` switch, which is off until the privacy lines are live and Robert has seen the pages.

The rules live in the database (`supabase/migrations/…_s1_e3_24_first_readers.sql` and the two files beside it), agreed with Vera (PRIVACY) and Nora (SAFETY) on 28 Dec 2026: who may be added follows the rules for messages, a name that doesn't exist and one that can't be added get the same answer, and the writer never learns who opened the chapter or why someone doesn't read it.

The writer's side:

- `components/FirstReadersPage.tsx`: `/write/s/:storySlug/c/:chapterCode/first-readers`. "Share with a few people first" in the Publish dialog leads here (`src/features/writing/hooks/useShareFirst.ts`, which saves the draft first).
- `components/StartSharing.tsx`: before sharing. People are only looked up; nobody hears anything until the writer presses Share.
- `components/SharedChapter.tsx`: once shared. Adding a person works at once; "Share the new version" shows when the draft has changed.
- `components/RatingTick.tsx`: the writer confirms the rating before each version is shared, because first readers may be under 18.
- `hooks/useFirstReaders.ts` and `api/firstReaders.ts`: the page, its actions and the refusals in words.

The reader's side:

- The request opens in the Inbox (`src/features/inbox/components/InboxFirstReaderRequest.tsx` draws `components/FirstReaderRequest.tsx`). Before Read it shows only the writer, the story and the rating.
- `components/FirstReadingPage.tsx`: `/inbox/first-readers/:itemId`, the chapter in the reader's own look with Laura's line, Stop reading, the three questions (`AnswerForm.tsx`), the answers once sent (`OwnAnswers.tsx`) and Report and Block. A closed chapter (`ClosedReading.tsx`) never says why it closed.
- `components/AnswersFromReader.tsx`: one reader's answers in the writer's Inbox (`/inbox?answers=…`), each with Report and Delete. Answers are drawn as plain words, so a web address is never a link.
- `hooks/useFirstReading.ts`, `hooks/useAnswersReceived.ts` and `api/firstReading.ts`: the item, the answers and what can be done with them.
- The addresses are in `src/lib/first-readers-addresses.ts`, because the editor, the Inbox and the notifications lead here.

Texts: `src/locales/<language>/firstReaders.json` (the writer) and `firstReading.json` (the reader), only on the website for now.

Tests: `components/FirstReadersPage.test.tsx`, `components/FirstReadingPage.test.tsx`, `e2e/first-readers.spec.ts`, `e2e/first-reading.spec.ts` and `supabase/tests/database/715` and `716`.
