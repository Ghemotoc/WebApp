/**
 * aboutNumbers: the live numbers at the end of the About us page (S1-E5-15; Robert, 22 Dec 2026,
 * 20:58 to 21:07 UTC).
 *
 * Who calls it: hooks/useAboutNumbers.ts, as the About us page opens.
 * What it calls next: about_page_numbers() in …101621_s1_e5_47_about_numbers_leave_out_zero.sql,
 * which passes on totals that a job counts every 10 minutes. The answer holds no name, ID or date of a
 * person, and the database leaves out every country with fewer than 5 members.
 */
import { z } from 'zod';

import type { AppSupabaseClient } from '@/lib/supabase';

/** The answer's shape. A total can be 0: the page then leaves its card out (S1-E5-47). */
const aboutNumbersSchema = z.object({
  members: z.number().int().nonnegative(),
  countries: z.array(z.object({ country: z.string(), members: z.number().int().positive() })),
  member_works: z.number().int().nonnegative(),
  languages: z.number().int().nonnegative(),
  classic_authors: z.number().int().nonnegative(),
  classic_works: z.number().int().nonnegative(),
});

/** One country and how many members it has. */
export interface AboutCountry {
  /** The two-letter country code ("SE"). */
  code: string;
  members: number;
}

/** The six numbers of the section; lib/aboutNumberCards.ts leaves out the card of a 0. */
export interface AboutNumbers {
  members: number;
  /** The largest first, five at most; empty while no country has 5 members. */
  countries: AboutCountry[];
  memberWorks: number;
  languages: number;
  classicAuthors: number;
  classicWorks: number;
}

/**
 * Reads the stored numbers.
 *
 * @param client - the shared Supabase client
 * @returns the numbers, or null when the database has nothing right to show
 * @throws when the database can't be reached or answers something unexpected
 */
export async function fetchAboutNumbers(client: AppSupabaseClient): Promise<AboutNumbers | null> {
  // Step 1: ask the database; it reads one stored line and counts nothing.
  const { data, error } = await client.rpc('about_page_numbers');
  if (error !== null) throw new Error(error.message);
  // Step 2: null means that there is nothing right to show today.
  if (data === null) return null;
  // Step 3: check the shape and use this app's names.
  const numbers = aboutNumbersSchema.parse(data);
  return {
    members: numbers.members,
    countries: numbers.countries.map(({ country, members }) => ({ code: country, members })),
    memberWorks: numbers.member_works,
    languages: numbers.languages,
    classicAuthors: numbers.classic_authors,
    classicWorks: numbers.classic_works,
  };
}
