/**
 * Staff accounts on the staff domain, seen from the member sign-in pages (story S1-E2-07c;
 * Robert, 1 Dec 2026).
 *
 * Who calls it: socialReturn.ts (every return from Google, Apple or Microsoft) and signUp.ts (the
 * sign-up form, before it sends anything).
 * What it calls next: finish_staff_sign_in() and is_staff_email()
 * (…_s1_e2_07c_staff_accounts.sql). The database decides on its own; these calls only let the
 * pages send a staff member to /staff and say "sign in on the staff site" in plain words.
 */
import type { AppSupabaseClient } from '@/lib/supabase';

/** Where a staff account goes after signing in: straight to the staff site (Robert, 1 Dec 2026). */
export const staffHomePath = '/staff';

/**
 * Makes or recognises the staff account behind the Google sign-in that just came back.
 *
 * @param client - the shared Supabase client, signed in
 * @returns true for a staff account (made now on its first sign-in), false for anyone else
 * Errors: throws when the database can't be reached; the return page then says it failed.
 */
export async function finishStaffSignIn(client: AppSupabaseClient): Promise<boolean> {
  const { data, error } = await client.rpc('finish_staff_sign_in');
  if (error !== null) throw new Error(`Could not check the staff sign-in: ${error.message}`);
  return data === 'staff';
}

/**
 * Says whether an address is on the staff domain, so the sign-up form can refuse it in words.
 *
 * @param client - the shared Supabase client
 * @param email - the address typed on the form
 * @returns true for a staff address; false when the question fails, because the sign-up trigger
 *   refuses a staff address anyway
 */
export async function isStaffEmail(client: AppSupabaseClient, email: string): Promise<boolean> {
  const { data, error } = await client.rpc('is_staff_email', { email });
  return error === null && data === true;
}
