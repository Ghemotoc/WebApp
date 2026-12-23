/**
 * aboutCoverWall: the story covers on the About us hero's wall (bundle ABOUT-3; board v5.8,
 * Robert, 19 Dec 2026, 16:06 UTC: "every cover linked, shuffled on every visit, from any public
 * story, members' and classics").
 *
 * Who calls it: hooks/useAboutCoverWall.ts, as the About us page opens.
 * What it calls next: about_cover_wall() in …about3_about_us_rebuild.sql, which picks up to 18
 * stories saved as all_ages: members' stories by writers aged 18 or over first, then classics, never
 * one hidden in the visitor's country or held back by moderation. The answer holds nothing
 * private: a visitor reads it signed out.
 */
import { z } from 'zod';

import {
  toListedStory,
  type ListedStory,
  type ListedStoryRow,
} from '@/features/discovery/api/storyLists';
import type { AppSupabaseClient } from '@/lib/supabase';

/** The answer's outer shape: a list of story cards (story_card_json). */
const coverWallSchema = z.array(z.unknown());

/**
 * Reads a fresh shuffle of covers.
 *
 * @param client - the shared Supabase client
 * @returns up to 18 stories, already shuffled
 * @throws when the database can't be reached or answers something unexpected
 */
export async function fetchAboutCoverWall(client: AppSupabaseClient): Promise<ListedStory[]> {
  // Step 1: ask the database; it applies every rule for the covers.
  const { data, error } = await client.rpc('about_cover_wall');
  if (error !== null) throw new Error(error.message);
  // Step 2: check the outer shape, then read each card as every story list does.
  const cards = coverWallSchema.parse(data ?? []) as ListedStoryRow[];
  return cards.map(toListedStory);
}
