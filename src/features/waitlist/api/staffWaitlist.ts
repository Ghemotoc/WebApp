/**
 * Staff › Waitlist's calls (bundle WAITLIST-1, story S1-E2-24), apart from the waiting person's
 * own (waitlist.ts) since S1-E1-29, because every page loads that file.
 *
 * Who calls it: features/staff/hooks/useStaffWaitlist.ts.
 * What it calls next: admin_waitlist(), admin_admit_from_waitlist() and admin_admit_waitlist_wave()
 * (…_waitlist1_02_waitlist.sql). The database checks who may ask and writes the audit log; this
 * file only passes the answers on and reads them with zod, so a changed answer fails loudly.
 * Privacy: the staff list carries an entry ID, the username and the country, never the user ID or
 * the email (rule 15).
 */
import { z } from 'zod';

import type { AppSupabaseClient } from '@/lib/supabase';

import { failureFromError, WaitlistError } from './waitlist';

/** The staff filters: writers ('write', which includes both), readers, or everyone (null). */
export type WaitlistFilter = 'write' | 'read' | null;

/** The answer's shape, as the function returns it. */
const staffWaitlistSchema = z.object({
  counts: z.object({
    waiting: z.number(),
    write: z.number(),
    read: z.number(),
    both: z.number(),
    admitted: z.number(),
  }),
  // 'open' says whether the country's market is open yet (MARKETS-2b); ZZ is "no country".
  countries: z.array(z.object({ country: z.string(), waiting: z.number(), open: z.boolean() })),
  matching: z.number(),
  people: z.array(
    z.object({
      entry_id: z.string(),
      handle: z.string().nullable(),
      display_name: z.string().nullable(),
      interest: z.enum(['write', 'read', 'both']),
      country: z.string().nullable(),
      joined_at: z.string(),
      email_confirmed: z.boolean(),
      market_open: z.boolean(),
    }),
  ),
});

/** Staff › Waitlist's answer: counts, countries and one page of people. */
export type StaffWaitlist = z.infer<typeof staffWaitlistSchema>;

/** One person waiting, as the staff list shows them. */
export type WaitingPerson = StaffWaitlist['people'][number];

/** What the staff list asks for. */
export interface StaffWaitlistQuery {
  interest: WaitlistFilter;
  /** Two letters, or null for every country. */
  country: string | null;
  pageSize: number;
  pageOffset: number;
}

/**
 * Reads the people waiting, with the counts (owner and admin only).
 *
 * @param client - the shared Supabase client
 * @param query - the filters and the page
 * @returns the counts, the countries and one page of people
 * Errors: throws WaitlistError ('not_allowed' for anyone but owner and admin).
 */
export async function fetchStaffWaitlist(
  client: AppSupabaseClient,
  query: StaffWaitlistQuery,
): Promise<StaffWaitlist> {
  const { data, error } = await client.rpc('admin_waitlist', {
    wanted_interest: query.interest ?? undefined,
    wanted_country: query.country ?? undefined,
    page_size: query.pageSize,
    page_offset: query.pageOffset,
  });
  if (error !== null) throw new WaitlistError(failureFromError(error));
  const parsed = staffWaitlistSchema.safeParse(data);
  if (!parsed.success) throw new WaitlistError('unreachable');
  return parsed.data;
}

/**
 * Lets the ticked people in; each gets the "You're in" email.
 *
 * @param client - the shared Supabase client
 * @param entryIds - the ticked entries (1 to 100)
 * @returns how many were let in
 * Errors: throws WaitlistError.
 */
export async function admitFromWaitlist(
  client: AppSupabaseClient,
  entryIds: string[],
): Promise<number> {
  const { data, error } = await client.rpc('admin_admit_from_waitlist', { entry_ids: entryIds });
  if (error !== null) throw new WaitlistError(failureFromError(error));
  return data;
}

/** A wave: who and how many. */
export interface WaitlistWave {
  interest: WaitlistFilter;
  country: string | null;
  howMany: number;
}

/**
 * Lets the next confirmed people in, oldest first, by interest and country.
 *
 * @param client - the shared Supabase client
 * @param wave - the filters and the size (1 to 1,000)
 * @returns how many were let in
 * Errors: throws WaitlistError ('refused' for a size outside 1 to 1,000).
 */
export async function admitWaitlistWave(
  client: AppSupabaseClient,
  wave: WaitlistWave,
): Promise<number> {
  const { data, error } = await client.rpc('admin_admit_waitlist_wave', {
    wanted_interest: wave.interest ?? '',
    wanted_country: wave.country ?? '',
    how_many: wave.howMany,
  });
  if (error !== null) throw new WaitlistError(failureFromError(error));
  return data;
}
