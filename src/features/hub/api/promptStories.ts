/**
 * promptStories: the stories written from a writing prompt, newest first (S1-E11-105).
 *
 * Who calls it: hooks/usePromptStories.ts. What it calls next: prompt_stories(), which leaves out
 * every story this reader may not see (drafts, deleted, moderated, above their rating, across a
 * block, hidden in their country) through the one check prompt_story_ids().
 */
import {
  toListedStory,
  type ListedStory,
  type ListedStoryRow,
} from '@/features/discovery/api/storyLists';
import type { AppSupabaseClient } from '@/lib/supabase';

/** A prompt's row. */
export interface PromptStories {
  /** How many stories there are for this reader, also beyond the cards that came. */
  total: number;
  /** Up to 21 cards, newest first. */
  stories: ListedStory[];
}

/**
 * Reads the stories of one prompt.
 *
 * @param client - the shared Supabase client
 * @param promptId - the prompt
 * @returns the stories; an empty row for a prompt nobody wrote from yet
 * @throws when the read fails
 */
export async function fetchPromptStories(
  client: AppSupabaseClient,
  promptId: string,
): Promise<PromptStories> {
  const { data, error } = await client.rpc('prompt_stories', { prompt_id: promptId });
  if (error !== null) throw new Error(`Could not read the prompt's stories: ${error.message}`);
  const row = data as unknown as { total: number; stories: ListedStoryRow[] };
  return { total: row.total, stories: row.stories.map(toListedStory) };
}
