# Names for characters

`/character-names`: real first names with their language and, when we know it, their meaning (S1-E3-28; drawings approved by Robert on 31 December 2026). Everybody may read it. Nothing about the reader or the names they look at is kept.

`/character-last-names`: the same pages for last names (S1-E3-34). Every component serves both kinds.

## The pages

- `/character-names`: one name on a card, "Help me pick", ten names and the list of languages.
- `/character-names/swedish`: the same for one language, with its letters. A language with few names, or without the letters A to Z, shows its one list here.
- `/character-names/swedish/t` and `/character-names/swedish/t/2`: a list, 200 names a page.

`src/lib/characterNames.ts` holds the addresses and the page titles for the screen and the server. `components/NamesRoute.tsx` picks the page.

## Who decides what

- **The database** picks the random names, sorts each list by the alphabet of its language and says which languages have a page: `character_names_page()`, `character_names_list()` and `random_character_names()`. A language needs 20 names.
- **The server** writes the names into the first HTML (`server/names-head.ts`, `functions/character-names/`). A list with few meanings in the page's language names its English page as the main one.
- **The screen** draws. `components/NameCard.tsx` is the large card, `HelpMePick.tsx` the questions (`HelpSteps.tsx`), `KindSwitch.tsx` the way from first names to last names, `TenNames.tsx` the ten names, `src/components/ui/PhoneFold.tsx` a part that folds on a phone.

## Search by meaning (S1-E3-35)

`components/NamesSearchForm.tsx` is the field, `hooks/useNamesSearch.ts` what it does. It starts only with the button or Enter and asks `search_character_names()`: names that mean the word, or else names spelled almost like it. The word is never kept, counted or put in an address (LEGAL and PRIVACY, 31 December 2026), so never add it to a query key, a title or a log. Other words for a meaning ("curajos" for "curaj") come from `content/names/search-words.csv`.

## "Use this name" (S1-E21-10)

`components/UseNameLink.tsx` is the link on every name: "Use" in a list, "Use this name" on the large card. It opens `/plan/new-character?name=…` in the Story Atlas, and a visitor signs up first. `src/lib/newCharacterAddress.ts` holds the address. What happens there is in `src/features/atlas/README.md`.

## The names themselves

They come from `content/names/`, not from a migration. The workflow "Load names" checks the files and loads them. Running it twice changes nothing, and it takes out only the last names in `removed-last-names.csv` (S1-E3-40). How to add names or meanings: `content/names/README.md`. Before the first load every address here says "This page isn't here".

## First names and last names (S1-E3-34)

The address says which kind a page shows. `NamesRoute.tsx` puts it into `NamesKindContext` (`hooks/useNamesKind.ts`), and every read, link and word under it follows. Words that differ are in `hooks/useKindWords.ts`. A page shows one kind only, and a first name and a last name never come together (LEGAL). Until last names are loaded, their pages say "This page isn't here" and nothing leads to them.

## Texts

`src/locales/<language>/names.json`, for the website only. Titles and descriptions are in `searchPages.json`, under `plainPages.characterNames`, with what differs for last names in `plainPages.characterLastNames`. What a language is called ("Swedish first names") comes from `content/names/languages.jsonl`, because the words change their form in most languages.

## Tests

`src/lib/characterNames.test.ts`, `lib/findLanguages.test.ts`, `server/names-head.test.ts`, `supabase/tests/database/742-character-names.test.sql`, `supabase/tests/database/749-search-names-by-meaning.test.sql`, `src/lib/newCharacterAddress.test.ts`, `supabase/tests/database/760-last-names.test.sql`, `e2e/character-names.spec.ts`, `e2e/character-last-names.spec.ts`, `e2e/names-search.spec.ts` and `e2e/use-this-name.spec.ts`.
