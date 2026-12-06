/**
 * Readers waiting: how many readers finished the last chapter readers can open of one of the
 * writer's own stories, for "3 readers waiting" on the Writing card (NEWLOOK-3c; boards A01 and
 * A03 of the website new look).
 *
 * Who calls it: hooks/useReadersWaiting.ts. What it calls next: the database function
 * my_story_readers_waiting() (migration newlook_hub_details), which answers only about the
 * caller's own story and sends null for a number from fewer than 5 readers (S1-E3-07
 * criterion 2), so nobody can be picked out.
 */
import type { AppSupabaseClient } from '@/lib/supabase';

/**
 * Reads how many readers wait for the story's next chapter.
 *
 * @param client - the shared Supabase client
 * @param storySlug - the writer's own story
 * @returns the number, 0 for none, or null when it comes from fewer than 5 readers
 * @throws when the database refuses (nobody signed in) or the call fails
 */
export async function fetchReadersWaiting(
  client: AppSupabaseClient,
  storySlug: string,
): Promise<number | null> {
  const { data, error } = await client.rpc('my_story_readers_waiting', { story_slug: storySlug });
  if (error !== null) throw new Error(`Could not read the readers waiting: ${error.message}`);
  // The generated type says number, but the "fewer than 5" rule sends null.
  return data as number | null;
}
