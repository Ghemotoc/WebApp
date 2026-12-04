/**
 * Reads Featured this week, the band at the top of Discover (story S1-E5-10, bundle LOOK-4a).
 *
 * Who calls it: hooks/useFeaturedStories.ts.
 * What it calls next: featured_stories_now() in …_look4a_02_featured_picks.sql, which gives the
 * staff's picks in order for this reader only: never a story above their rating, across a block,
 * hidden by moderators or by a writer who can no longer be featured (16 or over, active). The
 * cards have the same shape as every story list's, so toListedStory() reads them, plus staff's
 * note in English and Romanian (featured_note, S1-E11-52).
 */
import type { AppSupabaseClient } from '@/lib/supabase';

import { toListedStory, type ListedStory, type ListedStoryRow } from './storyLists';

/** Staff's note on a Featured story, in each language; null where there is none (S1-E11-52). */
export interface FeaturedNoteText {
  en: string | null;
  ro: string | null;
}

/** A Featured story: a story card with staff's note. */
export interface FeaturedStory extends ListedStory {
  featuredNote: FeaturedNoteText;
}

/** A card as featured_stories_now() sends it. */
type FeaturedStoryRow = ListedStoryRow & { featured_note?: FeaturedNoteText | null };

/**
 * Reads the Featured this week cards this reader may see.
 *
 * @param client - the shared Supabase client
 * @returns the stories in staff's order, each with its note
 * @throws Error when the read fails
 */
export async function fetchFeaturedStories(client: AppSupabaseClient): Promise<FeaturedStory[]> {
  // Step 1: ask the database; it applies every rule for this reader.
  const { data, error } = await client.rpc('featured_stories_now');
  if (error !== null) throw new Error(error.message);
  // Step 2: the answer is a JSON array of story cards, each with staff's note.
  const rows = (data ?? []) as unknown as FeaturedStoryRow[];
  return rows.map((row) => ({
    ...toListedStory(row),
    featuredNote: { en: row.featured_note?.en ?? null, ro: row.featured_note?.ro ?? null },
  }));
}
