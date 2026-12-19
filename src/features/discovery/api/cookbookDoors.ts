/**
 * cookbookDoors: the four genre doors under the Cookbooks and guides shelf on Read (COOK-4e,
 * board K06): Cookery, Crafts and making, Home and garden and Food and drink, each with how many
 * books this reader may see ("Cookery · 264 books").
 *
 * Who calls it: hooks/useCookbookDoors.ts.
 * What it calls next: cookbook_genre_counts() in …101301_cook4e_cookbook_shelf.sql, which counts
 * listed_stories(), so every reader rule a list applies (ratings, blocks, moderation, drafts,
 * countries, unlisted stories) holds for the counts too.
 */
import type { AppSupabaseClient } from '@/lib/supabase';

/** The genres behind the doors, in the board's order (COOK-0 added the first three). */
export const cookbookDoorGenres = [
  'cookery',
  'crafts_and_making',
  'home_and_garden',
  'food_writing',
] as const;

/** One of the four door genres. */
export type CookbookDoorGenre = (typeof cookbookDoorGenres)[number];

/** One door: its genre and how many books it opens onto. */
export interface CookbookDoor {
  genreSlug: CookbookDoorGenre;
  bookCount: number;
}

/**
 * Turns the function's answer into the doors, in the board's order. A genre the answer leaves
 * out, or a count that isn't a number, counts as 0, so a short answer never breaks the row.
 *
 * @param answer - cookbook_genre_counts()'s JSON object
 * @returns the four doors
 */
export function toCookbookDoors(answer: unknown): CookbookDoor[] {
  const counts = typeof answer === 'object' && answer !== null ? answer : {};
  return cookbookDoorGenres.map((genreSlug) => {
    const value: unknown = (counts as Record<string, unknown>)[genreSlug];
    return { genreSlug, bookCount: typeof value === 'number' ? value : 0 };
  });
}

/**
 * Reads the doors' counts for this reader.
 *
 * @param client - the shared Supabase client
 * @param language - the language filter, as the lists take it (one code, several separated by
 *   commas, or null for every language)
 * @returns the four doors
 * Errors: throws with Supabase's message when the database can't be reached.
 */
export async function fetchCookbookDoors(
  client: AppSupabaseClient,
  language: string | null,
): Promise<CookbookDoor[]> {
  const { data, error } = await client.rpc(
    'cookbook_genre_counts',
    language === null ? {} : { language },
  );
  if (error !== null) throw new Error(error.message);
  return toCookbookDoors(data);
}
