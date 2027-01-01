# Writing prompts

`/prompts`: about 3,000 prompts for stories, poems and plays (S1-E11-129; drawings approved by Robert on 31 December 2026). Everybody may read them. Nothing about the reader or the prompts they look at is kept.

## The pages

- `/prompts`: a prompt on a card, "Help me pick", the prompt of the week, five prompts of each kind and the questions.
- `/prompts/stories`, `/prompts/poems`, `/prompts/plays`: the first 24 of a kind and its topics.
- `/prompts/poems/nature`: every prompt of a topic, 24 in view at first.
- `/prompts/the-quiet-dragon-2`: one prompt with the stories written from it. The number finds it; an older name leads to the right address.
- `/prompts/earlier`: the weekly prompts and campaigns, drawn by `src/features/hub/` (`PromptsPage.tsx`). It also stands at `/prompts` while the library is empty.

`src/lib/promptLibrary.ts` holds the addresses, the topics and the page titles for the screen and the server. `components/PromptsRoute.tsx` picks the page.

## Who decides what

- **The database** picks the random prompt, says which topics have prompts in a language and which stories a reader may see: `prompt_library_page()`, `prompt_library_list()`, `library_prompt_page()` and `random_library_prompt()`. The stories come from `prompt_story_ids()`, like those of a weekly prompt.
- **The server** writes the prompts into the first HTML (`server/prompts-head.ts`, `functions/prompts/`). One prompt's page is for search engines only when a visitor can read a story on it.
- **The screen** draws. `hooks/usePromptPicker.ts` runs the card at the top: "Surprise me" and the two questions of "Help me pick".

## Writing from a prompt

`components/StartPromptLink.tsx` opens `/write/new?prompt=<ID>`, and a visitor signs up first. The story then carries the prompt's name as a tag, which leads to the prompt's page (`StoryTagChips`).

## The prompts themselves

They come from `content/prompts/`, not from a migration. The workflow "Load prompts" checks the file and loads it. How to add or change one: `content/prompts/README.md`. A new topic also needs a place in `topicsOfKind` and its words in every `prompts.json`.

## Texts

`src/locales/<language>/prompts.json`, for the website only.

## Tests

`src/lib/promptLibrary.test.ts`, `lib/readWords.test.ts`, `src/lib/useAnswerOnPress.test.tsx`, `server/prompts-head.test.ts`, `scripts/prompts/check-prompts.test.ts`, `supabase/tests/database/756-prompt-library.test.sql` and `e2e/prompt-library.spec.ts`.
