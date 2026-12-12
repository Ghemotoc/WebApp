/**
 * "N people writing right now" under the landing's hero (HERO-2; board A02, the faces strip).
 *
 * Who calls it: hooks/useWritingRightNow.ts (LandingFacts on the home page).
 * What it calls next: writing_right_now() (migration hero_2_writing_right_now), which anyone may
 * call, visitors included. It returns a total and up to six faces of adults who allow it, never a
 * user ID; with the writing_now_row flag off it returns nobody.
 */
import { z } from 'zod';

import type { AppSupabaseClient } from '@/lib/supabase';

/** The answer's shape, checked before the page uses it. */
const writingRightNowSchema = z.object({
  count: z.number().int().nonnegative(),
  faces: z.array(z.object({ handle: z.string(), display_name: z.string() })),
});

/** One face in the strip: the username for the profile link and the name shown beside it. */
export interface WritingFace {
  handle: string;
  displayName: string;
}

/** Who is writing right now. */
export interface WritingRightNow {
  /** How many members saved a chapter draft in the last 15 minutes (a total only). */
  count: number;
  /** Up to six faces, latest save first. */
  faces: WritingFace[];
}

/**
 * Reads who is writing right now.
 *
 * @param client - the Supabase client (signed in or not)
 * @returns the total and the faces
 * @throws Error when the server can't be reached or answers in an unknown shape
 */
export async function fetchWritingRightNow(client: AppSupabaseClient): Promise<WritingRightNow> {
  // Step 1: ask the database; it applies every rule (adults, open profiles, the switch, blocks).
  const { data, error } = await client.rpc('writing_right_now');
  if (error) throw new Error(error.message);
  // Step 2: check the shape and turn it into the names the page uses.
  const row = writingRightNowSchema.parse(data);
  return {
    count: row.count,
    faces: row.faces.map((face) => ({ handle: face.handle, displayName: face.display_name })),
  };
}
