/**
 * A staff member's own side menu pins and recent records (story S1-E11-42, STAFF-1; staff
 * redesign approved by Robert, 27 Nov 2026).
 *
 * Who calls it: hooks/useStaffPins.ts (the Pinned list and the Pin button) and
 * hooks/useRememberStaffRecord.ts (each record page the person opens).
 * What it calls next: the staff_preferences table (RLS: a staff member reads and writes only their
 * own row, in a staff session) and remember_staff_record(), which keeps the last 8 records, kind
 * and ID only (…_s1_e11_42_staff_preferences.sql).
 */
import type { AppSupabaseClient } from '@/lib/supabase';

/** The most pages a person may pin (criterion 1; the table refuses a seventh). */
export const MOST_PINS = 6;

/** The kinds of record the recent list keeps, as the database names them. */
export type StaffRecordKind = 'account' | 'case' | 'story' | 'ticket' | 'data_request' | 'mail';

/** One record page: its kind and the ID or reference in its address. */
export interface StaffRecordAddress {
  kind: StaffRecordKind;
  id: string;
}

/**
 * Reads the person's pins.
 *
 * @param client - the shared Supabase client
 * @returns the pinned staff addresses, in the order they were pinned (empty before the first pin)
 * Errors: throws when the database refuses or can't be reached.
 */
export async function fetchStaffPins(client: AppSupabaseClient): Promise<string[]> {
  // RLS returns only the caller's own row, so no filter is needed.
  const result = await client.from('staff_preferences').select('pinned_pages').maybeSingle();
  if (result.error !== null) throw new Error(result.error.message);
  return result.data?.pinned_pages ?? [];
}

/**
 * Saves the person's pins, starting their row the first time.
 *
 * @param client - the shared Supabase client
 * @param userId - the signed-in staff member (the policies refuse anyone else's row)
 * @param pins - every pinned address, in order, at most MOST_PINS
 * Errors: throws when the database refuses (a seventh pin, an address that isn't a staff page,
 *   outside a staff session) or can't be reached.
 */
export async function saveStaffPins(
  client: AppSupabaseClient,
  userId: string,
  pins: string[],
): Promise<void> {
  const result = await client
    .from('staff_preferences')
    .upsert({ user_id: userId, pinned_pages: pins }, { onConflict: 'user_id' });
  if (result.error !== null) throw new Error(result.error.message);
}

/**
 * Adds an opened record to the top of the person's recent list.
 *
 * @param client - the shared Supabase client
 * @param record - the record's kind and ID
 * Errors: throws when the database refuses or can't be reached.
 */
export async function rememberStaffRecord(
  client: AppSupabaseClient,
  record: StaffRecordAddress,
): Promise<void> {
  const result = await client.rpc('remember_staff_record', {
    record_kind: record.kind,
    record_id: record.id,
  });
  if (result.error !== null) throw new Error(result.error.message);
}

/** The record pages: the address before the ID, the kind, and the words that are pages, not IDs. */
const recordPages: { prefix: string; kind: StaffRecordKind; notIds: string[] }[] = [
  { prefix: '/staff/users/', kind: 'account', notIds: ['age-checks', 'invites'] },
  { prefix: '/staff/moderation/cases/', kind: 'case', notIds: [] },
  { prefix: '/staff/stories/', kind: 'story', notIds: [] },
  { prefix: '/staff/support/', kind: 'ticket', notIds: ['canned'] },
  { prefix: '/staff/data-requests/', kind: 'data_request', notIds: ['new'] },
  { prefix: '/staff/moderator-mail/', kind: 'mail', notIds: ['new'] },
];

/**
 * Decodes one part of an address, or gives it back as typed when it isn't valid percent-encoding
 * (a hand-typed "%" would otherwise throw).
 *
 * @param part - the part after a record page's prefix
 * @returns the decoded text
 */
function decodedPart(part: string): string {
  try {
    return decodeURIComponent(part);
  } catch {
    return part;
  }
}

/**
 * Says which record an address opens, if any.
 *
 * @param pathname - the address being shown, for example "/staff/users/6f1c…"
 * @returns the record's kind and ID, or null for a page that isn't one record
 */
export function recordFromAddress(pathname: string): StaffRecordAddress | null {
  for (const page of recordPages) {
    if (!pathname.startsWith(page.prefix)) continue;
    // Step 1: the ID is the one part after the prefix; deeper addresses are tabs of a list.
    const rest = decodedPart(pathname.slice(page.prefix.length));
    if (rest === '' || rest.includes('/') || page.notIds.includes(rest)) return null;
    // Step 2: the database keeps IDs of at most 64 characters.
    if (rest.length > 64) return null;
    return { kind: page.kind, id: rest };
  }
  return null;
}
