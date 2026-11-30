/**
 * "Tell me when you open here": confirming the address and leaving the list from the emailed
 * links (bundle G5, part a; story S1-E2-10; Robert, 7 Nov 2026, 11:57 UTC). Joining ended on
 * 30 Nov 2026, when sign-up opened to every country (MARKETS-3); these links still work for the
 * emails already sent.
 *
 * Who calls it: components/OpenHerePage.tsx.
 * What it calls next: confirm_opening_list() / leave_opening_list() in the database with the token
 * from the emailed link (…_g5a_opening_list.sql).
 */
import type { AppSupabaseClient } from '@/lib/supabase';

/** What following the emailed link can come to. */
export type LinkOutcome =
  | { kind: 'confirmed'; countryCode: string }
  | { kind: 'removed' }
  | { kind: 'not_found' }
  | { kind: 'unavailable' };

/**
 * Confirms the address from the emailed link.
 *
 * @param client - the Supabase client (signed out is fine)
 * @param token - the token after "#" in the link
 * @returns the country it waits for, 'not_found' for a link that no longer works, or 'unavailable'
 */
export async function confirmOpeningList(
  client: AppSupabaseClient,
  token: string,
): Promise<LinkOutcome> {
  const { data, error } = await client.rpc('confirm_opening_list', { token });
  if (error !== null) {
    return error.hint === 'not_found' ? { kind: 'not_found' } : { kind: 'unavailable' };
  }
  return { kind: 'confirmed', countryCode: data };
}

/**
 * Takes the address off the list from the emailed link. A link that matches nothing (already
 * removed or deleted after 7 days) counts as removed: the address is off the list either way.
 *
 * @param client - the Supabase client (signed out is fine)
 * @param token - the token after "#" in the link
 * @returns 'removed', or 'unavailable' when the database can't be reached
 */
export async function leaveOpeningList(
  client: AppSupabaseClient,
  token: string,
): Promise<LinkOutcome> {
  const { error } = await client.rpc('leave_opening_list', { token });
  return error === null ? { kind: 'removed' } : { kind: 'unavailable' };
}
