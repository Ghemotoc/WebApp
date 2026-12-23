/**
 * The languages stories are most often written in, for the empty language field (bundle RTL-2;
 * Robert, 30 Nov 2026: the field becomes a typing box like Genres, showing the 10 most used story
 * languages when empty).
 *
 * Who calls it: hooks/useMostUsedStoryLanguages.ts. What it calls: the database function
 * public.most_used_story_languages(), which counts only stories the caller may find (listed_story_ids()),
 * so it says nothing about a private draft.
 */
import type { AppSupabaseClient } from '@/lib/supabase';

/**
 * Reads the 10 most used story languages, most used first.
 *
 * @param client - the shared Supabase client
 * @returns language codes such as ['ro', 'en', 'sv']
 * Errors: throws with Supabase's message when the database can't be reached.
 */
export async function fetchMostUsedStoryLanguages(client: AppSupabaseClient): Promise<string[]> {
  const { data, error } = await client.rpc('most_used_story_languages');
  if (error !== null) throw new Error(`Could not read the most used languages: ${error.message}`);
  return data;
}
