/**
 * Staff accounts on the staff domain, seen from the member sign-in pages (story S1-E2-07c;
 * Robert, 1 Dec 2026).
 *
 * Who calls it: socialReturn.ts (every return from Google, Apple or Microsoft), signUp.ts (the
 * sign-up form, before it sends anything), and the staff sign-in page and StaffLayout, which
 * remember the staff address a signed-out person asked for (NEWLOOK-14, board S13).
 * What it calls next: finish_staff_sign_in() and is_staff_email()
 * (…_s1_e2_07c_staff_accounts.sql). The database decides on its own; these calls only let the
 * pages send a staff member to /staff and say "sign in on the staff site" in plain words.
 */
import type { AppSupabaseClient } from '@/lib/supabase';

/** Where a staff account goes after signing in: straight to the staff site (Robert, 1 Dec 2026). */
export const staffHomePath = '/staff';

/** The staff sign-in page (board S13): every /staff address sends a signed-out person here. */
export const staffSignInPath = '/staff/sign-in';

/** Where the staff address a signed-out person asked for waits during the trip to Google. */
const staffReturnKey = 'staff-sign-in-return';

/**
 * Says whether an address may be the place a staff member lands after signing in: only a staff
 * page, never the sign-in page itself and never another site (an open redirect).
 *
 * @param path - a path with its query, such as '/staff/moderation?tier=1'
 * @returns true when it is a staff page on this site
 */
export function isStaffReturnPath(path: string): boolean {
  if (!path.startsWith('/staff')) return false;
  if (path.startsWith('//')) return false;
  const pathname = path.split(/[?#]/)[0] ?? '';
  if (pathname !== '/staff' && !pathname.startsWith('/staff/')) return false;
  return pathname !== staffSignInPath;
}

/**
 * Remembers the staff address a signed-out person asked for, so signing in returns there
 * (board S13: "After signing in, it returns to that address; Today by default").
 *
 * @param path - the address asked for; anything that isn't a staff page is ignored
 */
export function rememberStaffReturn(path: string): void {
  if (!isStaffReturnPath(path)) return;
  try {
    window.sessionStorage.setItem(staffReturnKey, path);
  } catch {
    // Storage switched off: signing in then lands on Today, which is still correct.
  }
}

/**
 * Takes (and forgets) the remembered staff address.
 *
 * @returns the address, or Today (/staff) when none was kept or it isn't a staff page
 */
export function takeStaffReturn(): string {
  let kept: string | null = null;
  try {
    kept = window.sessionStorage.getItem(staffReturnKey);
    window.sessionStorage.removeItem(staffReturnKey);
  } catch {
    kept = null;
  }
  return kept !== null && isStaffReturnPath(kept) ? kept : staffHomePath;
}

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
