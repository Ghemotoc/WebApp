/**
 * What the database answers for the Story stats page (story PREMIUM-4; in one place for the website
 * and the apps since S1-E16-38).
 *
 * Every number is a total, and null means "fewer than 5". The premium sections are null for a
 * free writer once premium closes, and the read-through is null while every story is chosen.
 * Who uses it: src/features/story-stats/api/storyStats.ts, and scripts/contracts/app-api.ts, which
 * turns it into the apps' Kotlin class.
 * What it calls next: nothing.
 */
import { z } from 'zod';

/** A total, or null for "fewer than 5". */
const shownCount = z.int32().nullable();

/** One total with the period before and the change in percent (null when either side is under 5). */
export const comparedTotalSchema = z.object({
  now: shownCount,
  before: shownCount,
  change: z.number().nullable(),
});

/** The shape story_stats() returns for the writer's own story or stories. */
export const storyStatsSchema = z.object({
  outcome: z.literal('ok'),
  deep: z.boolean(),
  totals: z.object({
    reads: comparedTotalSchema,
    finished: comparedTotalSchema,
    likes: comparedTotalSchema,
    comments: comparedTotalSchema,
    followers: comparedTotalSchema,
    shares: comparedTotalSchema,
    finishedPercent: shownCount,
  }),
  chapters: z.array(
    z.object({
      storyTitle: z.string(),
      position: z.int32(),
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
        z.object({ position: z.int32(), reached: shownCount, percent: shownCount }),
      ),
    })
    .nullable(),
  countries: z.array(z.object({ country: z.string(), reads: shownCount })).nullable(),
  editions: z.array(z.object({ language: z.string(), reads: shownCount })).nullable(),
  hours: z.array(z.object({ weekday: z.int32(), hour: z.int32(), reads: shownCount })).nullable(),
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
