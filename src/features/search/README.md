# search

Search for stories, writers and Together (story S1-E5-04; user stories 1.7 and 1.8, boards
A07-Search and A08-SearchResults). The search field sits on the search page; elsewhere the top
bar's round search button (from 1024 px) and the tab bar's round Search button open it. Before a
search the page shows Recent searches (kept on this device only) and Writers to try. With a term,
the results come in tabs with their counts, Stories, Writers and Together, picked with a segmented
control; the Stories tab has its filters and sort in a column on the left (a sheet under 1024 px)
and one row per story.

- `lib/searchAddresses.ts`: the addresses (`/search?q=…`, `/search/stories`, `/search/writers`,
  `/search/tags`), the groups and the 2-letter minimum.
- `lib/searchFilters.ts`: the results tab (`?in=`) and the Stories tab's filters and sort in the
  address.
- `components/SearchMoodFilter.tsx`: the Mood drop-down among those filters (S1-E5-16): the twelve
  moods writers tick, `?mood=` in the address, filtered by `browse_stories()`.
- `components/SearchLanguageFilter.tsx`: the Language group; a language the browser can't name gets its
  English name from `src/lib/useRareLanguageNames.ts` (S1-E5-29).
- `lib/recentSearches.ts`: the last five searches, in this browser's localStorage only.
- `api/search.ts`: `search_writers()` and `search_tags()`. Stories come through the story list
  machinery (`browse_stories('search', term)`), so ratings, blocks and moderation are checked in
  one place. Together comes from the forums' `search_forum_posts()` (`useForumSearch`).
- `hooks/useSearchSuggestion.ts` and `components/SearchCorrectionLine.tsx`: typo fixes (SEARCH-2a,
  boards A08b and A08c): `search_suggestion()` gives the corrected words; with nothing found as
  typed every tab shows them under "Showing results for …", otherwise "Did you mean …?" sits above
  the stories.
- `hooks/useSearchUnderstanding.ts`, `lib/searchUnderstanding.ts` and
  `components/SearchUnderstoodChips.tsx`: filters read from plain words (SEARCH-2c, board A08b):
  `understand_search()` reads genre, category, language, status, length and rating words; they apply as filters,
  show as chips above the stories, and a chip's cross takes one off (`plain=` in the address).
- `hooks/useSearchMeaning.ts` and `api/searchMeaning.ts`: search by meaning (SEARCH-2d): with the
  `semantic_search` switch on and the Best match sort, `/api/search` turns the words into a vector
  that goes to `browse_stories()` as `query_meaning`; without it, search is by words alone.
- `hooks/useSearchGroupList.ts`: writers and tags, 24 a page with Load more (the Writers tab and the
  writers and tags See all pages).
- `components/`: `SearchForm` (the field, a round × to clear, and Search; nothing is searched before
  Search or Enter, S1-E5-28), `SearchPage`,
  `RecentSearches`, `SearchResults` (the tabs), `SearchStoriesTab` with `SearchFilterFields` and
  `StoryResultRow`, `WriterResultRow`, `SearchGroupPage`, `WriterResultCard` and `TagResultCard`.
  The stories See all page is the shared `StoryListPage` at `/search/stories`, sorted by best
  match.

The database half is `supabase/migrations/…_s1_e5_04_search.sql`, with the typo fixes in
`…_search_2a_typo_fixes.sql` and word forms in every story language in
`…_search_2b_word_forms.sql`.
- S1-E5-41: the stories are asked first. `search_writers()` and `story_languages_written_in()` wait
  until they have answered, so one search doesn't send every heavy question at the same moment.
- SEARCH-2e: `api/searchMeasure.ts` and `hooks/useSearchMeasure.ts` count each finished search once, by size only (`count_search()`, the `search_performed` event).
- In a story row the title is the link, stretched over the whole row; a classic writer's name is a link
  of its own to `/authors/<slug>` when that writer has a page (S1-E5-17).
