/**
 * enoughStories: a few plain published stories, so the public rows on Home and Read show.
 *
 * Why: since S1-E5-24 a public row with fewer than five stories in any language stays off the
 * page, and the seed has no published story. A spec that needs a row to show, for its adverts, its
 * cards or its look, puts these in first and takes them away after.
 * What it makes: stories for all ages by one throwaway writer, each with one published chapter and
 * a popular score just above zero, so a spec's own story still comes first in Popular.
 * Who uses it: the specs that look at Home's and Read's rows. What it calls: runSql() for the rows
 * and ensureTestMember() for the writer. Test data only.
 */
import { runSql } from './database';
import { ensureTestMember } from './longContent';

/** The throwaway writer: a synthetic address, local only. */
const writerEmail = 'enough-stories-e2e@example.com';

/** Which stories to make. */
export interface EnoughStoriesOptions {
  /** How many; five is the fewest a public row shows. */
  count?: number;
  /** The stories' language, such as "en". */
  language?: string;
  /** The category's slug. */
  category?: string;
  /** Whether they are finished, for the Completed row. */
  isCompleted?: boolean;
  /** Whether they came out today, for the New and rising row; otherwise a year ago. */
  isNew?: boolean;
}

/** Takes the stories away again, with the jobs their chapters queued (QA-3). */
export function removeEnoughStories(): void {
  runSql(`
    delete from public.jobs where payload ->> 'chapter_id' in
      (select id::text from public.chapters where code like 'enough%');
    delete from public.chapters where code like 'enough%';
    delete from public.stories where slug like 'enough-stories-%';`);
}

/**
 * Puts the stories in, after taking away any left from before.
 *
 * @param options - see EnoughStoriesOptions; five English stories in Fiction when left out
 */
export function addEnoughStories(options: EnoughStoriesOptions = {}): void {
  const { count = 5, language = 'en', category = 'fiction' } = options;
  const { isCompleted = false, isNew = false } = options;
  const cameOut = isNew ? 'now()' : "now() - interval '1 year'";
  // Step 1: the writer, then a clean start.
  ensureTestMember(writerEmail, 'enoughstoriese2e');
  removeEnoughStories();
  // Step 2: the stories, by default a year old, so the "New" lists show the spec's own first.
  runSql(`
    insert into public.stories (user_id, slug, title, language_code, category_id,
        completion_status, rating, first_published_at, last_chapter_published_at)
      select account.id, 'enough-stories-' || number, 'Enough stories ' || number, '${language}',
        (select id from public.categories where slug = '${category}'),
        '${isCompleted ? 'completed' : 'ongoing'}', 'all_ages',
        ${cameOut}, ${cameOut}
      from auth.users as account, generate_series(1, ${String(count)}) as number
      where account.email = '${writerEmail}';
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
        word_count, status, published_title, published_body, published_word_count,
        first_published_at)
      select id, user_id, 'enough' || lpad(split_part(slug, '-', 3), 2, '0'), 1, 'One', 'Text.',
        900, 'published', 'One', 'Text.', 900, ${cameOut}
      from public.stories where slug like 'enough-stories-%';
    insert into public.story_scores (story_id, score)
      select id, 0.000001 from public.stories where slug like 'enough-stories-%'
      on conflict (story_id) do update set score = excluded.score;`);
}
