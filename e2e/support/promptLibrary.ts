/**
 * Writing prompts for the browser tests of their pages (S1-E11-129). A new database holds none in its
 * library: the real 3,000 come later, from the workflow "Load prompts".
 *
 * Who calls it: prompt-library.spec.ts and size-and-fit.spec.ts. What it calls: runSql, on the local
 * database only.
 */
import { readFileSync } from 'node:fs';

import { runSql } from './database';

/** One line of content/prompts/prompts.jsonl. */
interface FilePrompt {
  number: number;
  kind: 'story' | 'poem' | 'play';
  topic: string;
  is_first_view: boolean;
  is_listed: boolean;
  names: Record<string, string>;
  words: Record<string, string>;
}

/** How many prompts about nature the tests have: more than the 24 a page shows at first. */
export const naturePrompts = 30;

/** Takes the library and the stories of these tests out again, and brings the loaded weeks back. */
export function removePromptLibrary(): void {
  runSql(`delete from public.stories where title like '%(e2e library)';
    delete from public.writing_prompts
      where prompt_kind = 'library' or prompt_en like '%(e2e library).';
    update public.writing_prompts set deleted_at = null where deleted_at = '2001-01-03';`);
}

/**
 * Puts a part of the real file in: the fifteen of the main page, and thirty about nature. The prompt of
 * the week is this spec's own, so the page has one on any date.
 *
 * @returns the prompts, in the order of their numbers
 */
export function seedPromptLibrary(): FilePrompt[] {
  removePromptLibrary();
  // Step 1: the fifteen on the main page and the first thirty about nature.
  const listed = readFileSync('content/prompts/prompts.jsonl', 'utf8')
    .split('\n')
    .filter((line) => line !== '')
    .map((line) => JSON.parse(line) as FilePrompt)
    .filter((prompt) => prompt.is_listed);
  const firstView = listed.filter((prompt) => prompt.is_first_view);
  const nature = listed.filter((prompt) => prompt.topic === 'nature').slice(0, naturePrompts);
  const chosen = new Set([...firstView, ...nature]);
  const prompts = [...chosen].sort((one, other) => one.number - other.number);
  // Step 2: a command holds about 100,000 signs, so they go in by tens.
  for (let start = 0; start < prompts.length; start += 10) {
    runSql(`insert into public.writing_prompts (prompt_kind, starts_on, library_number, writing_kind,
        topic, is_first_view, tag_names, prompt_en, prompt_ro, other_words)
      select 'library', public.romania_today(), (line ->> 'number')::integer, line ->> 'kind',
        line ->> 'topic', (line ->> 'is_first_view')::boolean, line -> 'names',
        line -> 'words' ->> 'en', line -> 'words' ->> 'ro', (line -> 'words') - array['en', 'ro']
      from jsonb_array_elements(
        $prompts$${JSON.stringify(prompts.slice(start, start + 10))}$prompts$::jsonb) as line;`);
  }
  // Step 3: the week's prompt; the loaded ones wait until the tests are over.
  runSql(`update public.writing_prompts set deleted_at = '2001-01-03'
      where prompt_kind = 'weekly' and deleted_at is null;
    insert into public.writing_prompts (prompt_en, tag_names, prompt_kind, starts_on)
    values ('A letter arrives twenty years late (e2e library).', '{"en": "The late letter"}',
      'weekly', public.romania_today());`);
  return prompts;
}

/**
 * Publishes a story by the seed's adult_writer from one prompt.
 *
 * @param number - the prompt's number
 */
export function addStoryFromPrompt(number: number): void {
  runSql(`with made as (
      insert into public.stories (user_id, title, slug, blurb, category_id, language_code, rating,
        first_published_at, writing_prompt_id)
      select profiles.id, 'The moss knew first (e2e library)', 'the-moss-knew-first-e2e-library',
        'A story.', (select id from public.categories where slug = 'fiction'), 'en', 'all_ages',
        now(), (select id from public.writing_prompts where library_number = ${String(number)})
      from public.profiles where handle = 'adult_writer' returning id, user_id)
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    select id, user_id, 'promlib1', 1, 'One', 'Text.', 1, 'published', 'One', 'Text.', 1, now()
    from made;`);
}
