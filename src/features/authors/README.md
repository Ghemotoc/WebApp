# authors

The page of a classic writer, `/authors/<slug>` (story S1-E5-17; board A20). Members have their
profile in `src/features/profiles`; this folder is only for writers of classics, who have no
account.

A writer has a page when this reader may open three or more of their works (Robert, 26 Dec 2026).
The database decides it for each reader, in `classic_author_page()`: a book hidden in the reader's
country or rated above their age neither shows nor counts, an edition or a translation counts once,
and a collection such as "Traditional" never has a page. The third work gives the page by itself.
For a writer whose works are spread over languages, a person counts them and sets
`classic_authors.works_by_hand` (S1-E5-33). Portraits sit in the `author-portraits` storage folder.

- `api/authorPage.ts`: reads the page and the portrait's address.
- `hooks/useAuthorPage.ts`: the page and the portrait; `hooks/useAuthorWorks.ts`: the other works,
  20 at a time, through `browse_stories('classic_author', …)`.
- `components/AuthorPage.tsx`: the whole page: `AuthorHero` (name and who the writer was),
  `AuthorFacts` (works, years, languages and the main button), `AuthorLife` (the biography, its
  languages and sources, and the fun fact), `AuthorStartHere` and `AuthorWorks` (one grid, the
  kinds as filters).
- `lib/authorAddress.ts`: the address, used by every link to the page. `lib/authorWords.ts`: the
  years, the languages and which language a text shows in.
- The texts are in `src/locales/<code>/authorPages.json`, loaded with the page.

A writer without a biography keeps the facts and the works. Nothing stands in for the missing text,
because a biography is written only from sources somebody opened (Robert, 22 Dec 2026). A text
missing in the page's language shows in English and says so to screen readers.

What search engines read first is in `server/author-head.ts`; the title and description are in
`plainPages.classicAuthor` of `searchPages.json` and written by `src/lib/pageHeadWords.ts` for both.
