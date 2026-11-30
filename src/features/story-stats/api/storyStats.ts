/**
 * Reads the Story stats page's numbers (story PREMIUM-4; Robert, 30 Nov 2026; boards D22, D23).
 *
 * Every number is a total, and null means "fewer than 5". The premium sections are null for a
 * free writer once premium closes, so the page shows the Premium note there instead.
 * Who calls it: ../hooks/useStoryStats.ts. What it calls: story_stats() in the database
 * (supabase/migrations/…_premium4_02_story_stats.sql), which lets only the writer read them.
 */
import { z } from 'zod';

import type { AppSupabaseClient } from '@/lib/supabase';

/** A total, or null for "fewer than 5". */
const shownCount = z.number().int().nullable();

/** One total with the period before and the change in percent (null when either side is under 5). */
const comparedTotal = z.object({
  now: shownCount,
  before: shownCount,
  change: z.number().nullable(),
});

/** The shape story_stats() returns for the writer's own story or stories. */
const storyStatsSchema = z.object({
  outcome: z.literal('ok'),
  deep: z.boolean(),
  totals: z.object({
    reads: comparedTotal,
    finished: comparedTotal,
    likes: comparedTotal,
    comments: comparedTotal,
    followers: comparedTotal,
    shares: comparedTotal,
    finishedPercent: shownCount,
  }),
  chapters: z.array(
    z.object({
      storyTitle: z.string(),
      position: z.number().int(),
      title: z.string(),
      reads: shownCount,
      likes: shownCount,
      comments: shownCount,
      likesPer100: z.number().nullable(),
      commentsPer100: z.number().nullable(),
    }),
  ),
  readThrough: z
    .object({
      starters: shownCount,
      chapters: z.array(
        z.object({ position: z.number().int(), reached: shownCount, percent: shownCount }),
      ),
    })
    .nullable(),
  countries: z.array(z.object({ country: z.string(), reads: shownCount })).nullable(),
  editions: z.array(z.object({ language: z.string(), reads: shownCount })).nullable(),
  hours: z
    .array(z.object({ weekday: z.number().int(), hour: z.number().int(), reads: shownCount }))
    .nullable(),
  sources: z.array(z.object({ source: z.string(), reads: shownCount })).nullable(),
  saves: z
    .object({
      bookshelves: shownCount,
      savedForLater: shownCount,
      library: shownCount,
      shares: shownCount,
      quoteCards: shownCount,
    })
    .nullable(),
});

/** The numbers of one Story stats page. */
export type StoryStats = z.infer<typeof storyStatsSchema>;

/** One chapter's row. */
export type StatsChapter = StoryStats['chapters'][number];

/** One total with its comparison. */
export type ComparedTotal = z.infer<typeof comparedTotal>;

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
