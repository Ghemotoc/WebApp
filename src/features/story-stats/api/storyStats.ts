/**
 * Reads the Story stats page's numbers (story PREMIUM-4; Robert, 30 Nov 2026; boards D22, D23).
 *
 * Every number is a total, and null means "fewer than 5". The premium sections are null for a
 * free writer once premium closes, so the page shows the Premium note there instead.
 * Who calls it: ../hooks/useStoryStats.ts. What it calls: story_stats() in the database
 * (supabase/migrations/…_premium4_02_story_stats.sql), which lets only the writer read them, and
 * src/schemas/storyStats.ts for the answer's shape, which the apps share.
 */
import type { z } from 'zod';

import type { AppSupabaseClient } from '@/lib/supabase';
import { storyStatsSchema, type comparedTotalSchema } from '@/schemas/storyStats';

/** The numbers of one Story stats page. */
export type StoryStats = z.infer<typeof storyStatsSchema>;

/** One chapter's row. */
export type StatsChapter = StoryStats['chapters'][number];

/** One total with its comparison. */
export type ComparedTotal = z.infer<typeof comparedTotalSchema>;

/** What the page asks for. */
export interface StoryStatsRequest {
  /** One of the writer's stories, or null for every story. */
  storySlug: string | null;
  /** The period's first and last Romanian days, "YYYY-MM-DD", both included. */
  firstDay: string;
  lastDay: string;
}

/**
 * Reads the numbers.
 *
 * @param client - the signed-in Supabase client
 * @param request - the story (or every story) and the period
 * @returns the numbers, or null when the story isn't the writer's
 * @throws an error with Supabase's message when the call fails or the answer has another shape
 */
export async function fetchStoryStats(
  client: AppSupabaseClient,
  request: StoryStatsRequest,
): Promise<StoryStats | null> {
  // Step 1: ask the database; it checks the story is the caller's.
  const { data, error } = await client.rpc('story_stats', {
    // The generated type says string, but null asks for every story (the SQL default path).
    story_slug: request.storySlug as string,
    first_day: request.firstDay,
    last_day: request.lastDay,
  });
  if (error !== null) throw new Error(`Could not read the story stats: ${error.message}`);
  // Step 2: someone else's story is "not found"; anything else must have the page's shape.
  if (
    typeof data === 'object' &&
    data !== null &&
    'outcome' in data &&
    data.outcome === 'not_found'
  ) {
    return null;
  }
  return storyStatsSchema.parse(data);
}
