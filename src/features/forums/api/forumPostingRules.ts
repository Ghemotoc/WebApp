/**
 * A forum's posting rules for New thread: the hint under "First post" in the reader's language and
 * the most words a post may have (F04, board F04-NewThread, user story 7.4).
 *
 * Who calls it: hooks/useForumPostingRules.ts.
 * What it calls next: forum_posting_rules() (…_f04_forum_posting_hint_word_limit.sql), which anyone
 * may call. The limit itself is kept by the database on every post (forum_posts_keep_word_limit);
 * this only lets the page say it first.
 */
import type { AppSupabaseClient } from '@/lib/supabase';

/** What New thread says about one forum. */
export interface ForumPostingRules {
  /** Empty when staff wrote none. */
  hint: string;
  /** Null when the forum has no word limit. */
  wordLimit: number | null;
}

/** The answer for a forum that has neither, or isn't there. */
export const noPostingRules: ForumPostingRules = { hint: '', wordLimit: null };

/**
 * Reads one forum's posting rules.
 *
 * @param client - the shared Supabase client
 * @param forumSlug - the forum's address
 * @param languageCode - the interface language
 * @returns the rules; none for an unknown forum
 * @throws Error when the database can't be reached
 */
export async function fetchForumPostingRules(
  client: AppSupabaseClient,
  forumSlug: string,
  languageCode: string,
): Promise<ForumPostingRules> {
  const { data, error } = await client.rpc('forum_posting_rules', {
    forum_slug: forumSlug,
    language_code: languageCode,
  });
  if (error !== null) throw new Error(`Could not read the forum's posting rules: ${error.message}`);
  // Step 1: an unknown forum answers null; it has no rules.
  if (data === null || typeof data !== 'object' || Array.isArray(data)) return noPostingRules;
  const limit = data['word_limit'];
  return {
    hint: typeof data['hint'] === 'string' ? data['hint'] : '',
    wordLimit: typeof limit === 'number' ? limit : null,
  };
}
