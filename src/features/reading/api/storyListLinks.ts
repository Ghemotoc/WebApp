/**
 * The saved-search pages a story's own labels lead to, for "More like this" on the story page
 * (MORELINKS-1; Robert, 17 Dec 2026, proposal 4 of the genres and tags doc: "each story page links
 * to its own combinations ('More sad poems')").
 *
 * Who calls it: hooks/useStoryListLinks.ts.
 * What it calls next: story_list_links() (…_morelinks1_story_list_links.sql), which answers only
 * for a story search engines may list and only with pages that are listed (SAVED-1).
 */
import type { AppSupabaseClient } from '@/lib/supabase';
import { repeatsShorterSearch, type SavedSearchParts } from '@/lib/savedSearch';

/**
 * Reads the story's links, in the order the page shows them. A link that would show a second time
 * under the same name is left out (S1-E5-44).
 *
 * @param client - the shared Supabase client
 * @param storySlug - the story's address
 * @returns each link's filters (form, genre, mood; null where the search leaves one out)
 * @throws Error when the database can't be reached
 */
export async function fetchStoryListLinks(
  client: AppSupabaseClient,
  storySlug: string,
): Promise<SavedSearchParts[]> {
  const { data, error } = await client.rpc('story_list_links', { story_slug: storySlug });
  if (error !== null) throw new Error(`Could not read the story's list links: ${error.message}`);
  return data
    .map((row) => ({
      categorySlug: row.category_slug,
      genreSlug: row.genre_slug,
      moodSlug: row.mood_slug,
    }))
    .filter((parts) => !repeatsShorterSearch(parts));
}
