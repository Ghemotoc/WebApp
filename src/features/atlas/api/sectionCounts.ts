/**
 * sectionCounts: how many things each Story Atlas section of one story holds, for the numbers
 * beside the sections (NEWLOOK-8a, boards E21 to E34: "Characters 10", "Readers 3 on"), with the
 * story's category and the areas its menu shows (NEWLOOK-8a-2, board E38).
 *
 * Who calls it: hooks/useAtlasSectionCounts.ts. What it calls: the atlas_section_counts() database
 * function (supabase/migrations/…_newlook_8a_atlas_section_counts.sql), which answers only for the
 * caller's own live story and carries numbers only.
 */
import type { AppSupabaseClient } from '@/lib/supabase';

import type { PlanArea } from '../lib/planAreas';

/** The counts, one per section that has one (At a glance and Marketing have none). */
export interface AtlasSectionCounts {
  /** The story's category, which names some sections (Notes, Order of poems; board E38). */
  categorySlug: string;
  /** The areas the menu shows (plan_areas(), NEWLOOK-8a-2). */
  areas: PlanArea[];
  characters: number;
  relationships: number;
  world: number;
  storyline: number;
  ideas: number;
  /** How many areas readers can see. */
  readers: number;
}

/** The cache key of one story's counts. */
export const atlasSectionCountsQueryKey = (userId: string | null, slug: string) => [
  'atlas-section-counts',
  userId,
  slug,
];

/** The answer as atlas_section_counts() gives it. */
interface CountsRow extends Omit<AtlasSectionCounts, 'categorySlug'> {
  outcome: 'ok';
  category_slug: string;
}

/**
 * Reads one story's counts.
 *
 * @param client - the signed-in Supabase client
 * @param slug - the story's address
 * @returns the counts, or null when the story isn't the writer's live story
 * @throws Error when the database can't be reached or answers something unexpected
 */
export async function fetchAtlasSectionCounts(
  client: AppSupabaseClient,
  slug: string,
): Promise<AtlasSectionCounts | null> {
  const { data, error } = await client.rpc('atlas_section_counts', { story_slug: slug });
  if (error !== null) throw new Error(`Could not read the Story Atlas counts: ${error.message}`);
  const answer = data as { outcome?: string } | null;
  if (answer?.outcome === 'not_found') return null;
  if (answer?.outcome !== 'ok') {
    throw new Error(`Unexpected answer from atlas_section_counts: ${JSON.stringify(data)}`);
  }
  const row = answer as CountsRow;
  return {
    categorySlug: row.category_slug,
    areas: row.areas,
    characters: row.characters,
    relationships: row.relationships,
    world: row.world,
    storyline: row.storyline,
    ideas: row.ideas,
    readers: row.readers,
  };
}
