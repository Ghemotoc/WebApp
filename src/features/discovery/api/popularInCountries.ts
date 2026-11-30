/**
 * The "Popular in" countries: every country we have members in (Robert, 30 Nov 2026: "Popular in
 * should show only in the countries we have users", any country, not only the focus markets;
 * bundle MARKETS-2, part d).
 *
 * Who calls it: hooks/usePopularIn.ts, for the drop-down on Discover and the Popular See all page.
 * What it calls next: popular_in_countries_with_members(), which anyone may call. It answers every
 * country at least one confirmed member lives in, codes only, never how many.
 */
import { getSupabaseClient } from '@/lib/supabase';

/**
 * Reads the countries that have at least one member.
 *
 * @returns the two-letter codes in code order, for example ['DE', 'RO', 'SE']
 * Errors: throws with the database's message when they can't be read.
 */
export async function fetchPopularInCountriesWithMembers(): Promise<string[]> {
  const client = await getSupabaseClient();
  if (client === null) throw new Error('The app is not connected to its database.');
  const { data, error } = await client.rpc('popular_in_countries_with_members');
  if (error !== null) throw new Error(`Could not read the Popular in countries: ${error.message}`);
  return data;
}
