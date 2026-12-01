/**
 * A staff member's own side menu pins and recent records (story S1-E11-42, STAFF-1; staff
 * redesign approved by Robert, 27 Nov 2026).
 *
 * Who calls it: hooks/useStaffPins.ts (the Pinned list and the Pin button),
 * hooks/useRememberStaffRecord.ts (each record page the person opens) and, since S1-E11-46,
 * hooks/useQueueKeysSetting.ts (whether the queue's one-letter keys are on) and, since S1-E11-48,
 * hooks/useRecordSections.ts (which folding sections of a record page stay open) and, since
 * S1-E11-54, hooks/useSavedViews.ts (the person's own named views of a list).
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

/**
 * Reads whether the caller's queue keys are on (S1-E11-46; WCAG 2.1.4 asks for a way to turn
 * one-letter keys off).
 *
 * @param client - a signed-in Supabase client in a staff session
 * @returns true when on, which is also the answer before the person ever chose
 * Errors: throws with the database's message when the read fails.
 * Where it fits: the Report queue's keys and the keys dialog's switch.
 */
export async function fetchQueueKeysOn(client: AppSupabaseClient): Promise<boolean> {
  // RLS returns only the caller's own row, so no filter is needed; no row means the default.
  const result = await client.from('staff_preferences').select('queue_keys_on').maybeSingle();
  if (result.error !== null) throw new Error(result.error.message);
  return result.data?.queue_keys_on ?? true;
}

/**
 * Saves whether the caller's queue keys are on, starting their row when there is none.
 *
 * @param client - a signed-in Supabase client in a staff session
 * @param userId - the caller's own user ID (RLS refuses any other)
 * @param isOn - the new choice
 * Errors: throws with the database's message when the save is refused.
 * Where it fits: the switch in the keys dialog.
 */
export async function saveQueueKeysOn(
  client: AppSupabaseClient,
  userId: string,
  isOn: boolean,
): Promise<void> {
  const result = await client
    .from('staff_preferences')
    .upsert({ user_id: userId, queue_keys_on: isOn }, { onConflict: 'user_id' });
  if (result.error !== null) throw new Error(result.error.message);
}

/** The kinds of record page whose folding sections are remembered (story S1-E11-48). */
export type RecordPageKind =
  'account' | 'case' | 'story' | 'data_request' | 'ticket' | 'mail' | 'contest' | 'campaign';

/**
 * Which sections a person keeps open, by kind of record page: true open, false closed. A section
 * with no entry takes the page's own default.
 */
export type RecordSectionsChoice = Partial<Record<RecordPageKind, Record<string, boolean>>>;

/**
 * Reads which record page sections the caller keeps open (S1-E11-48).
 *
 * @param client - a signed-in Supabase client in a staff session
 * @returns the remembered choices, empty before the person ever folded a section
 * Errors: throws with the database's message when the read fails.
 * Where it fits: every RecordPage, through hooks/useRecordSections.ts.
 */
export async function fetchRecordSections(
  client: AppSupabaseClient,
): Promise<RecordSectionsChoice> {
  // RLS returns only the caller's own row, so no filter is needed; no row means no choices yet.
  const result = await client.from('staff_preferences').select('record_sections').maybeSingle();
  if (result.error !== null) throw new Error(result.error.message);
  const stored = result.data?.record_sections;
  // The table's check keeps the shape {kind: {section: boolean}}, so an object is that shape.
  if (stored === undefined || stored === null || typeof stored !== 'object') return {};
  if (Array.isArray(stored)) return {};
  return stored as RecordSectionsChoice;
}

/**
 * Saves which record page sections the caller keeps open, starting their row when there is none.
 *
 * @param client - a signed-in Supabase client in a staff session
 * @param userId - the caller's own user ID (RLS refuses any other)
 * @param choice - every remembered choice, for every kind of page
 * Errors: throws with the database's message when the save is refused (an unknown kind or
 *   section name, more than 20 sections, outside a staff session).
 * Where it fits: a section's heading button, and Open all and Close all.
 */
export async function saveRecordSections(
  client: AppSupabaseClient,
  userId: string,
  choice: RecordSectionsChoice,
): Promise<void> {
  const result = await client
    .from('staff_preferences')
    .upsert({ user_id: userId, record_sections: choice }, { onConflict: 'user_id' });
  if (result.error !== null) throw new Error(result.error.message);
}

/** The staff lists that offer saved views (story S1-E11-54). */
export type SavedViewList = 'queue' | 'accounts' | 'stories' | 'tickets' | 'data_requests' | 'mail';

/** One saved view: an id the page made, the name the person typed, and the list's choices. */
// A type, not an interface, so it fits the database's Json type when saved.
export type SavedView = {
  id: string;
  name: string;
  filters: Record<string, string>;
};

/** A person's saved views, by list. */
export type SavedViewsChoice = Partial<Record<SavedViewList, SavedView[]>>;

/**
 * Reads the caller's own saved list views (S1-E11-54).
 *
 * @param client - a signed-in Supabase client in a staff session
 * @returns the views, empty before the person saves one
 * Errors: throws with the database's message when the read fails.
 * Where it fits: every list with view tabs, through hooks/useSavedViews.ts.
 */
export async function fetchSavedViews(client: AppSupabaseClient): Promise<SavedViewsChoice> {
  // RLS returns only the caller's own row, so no filter is needed; no row means no views yet.
  const result = await client.from('staff_preferences').select('saved_views').maybeSingle();
  if (result.error !== null) throw new Error(result.error.message);
  const stored = result.data?.saved_views;
  // The table's check keeps the shape {list: [{id, name, filters}]}, so an object is that shape.
  if (stored === undefined || stored === null || typeof stored !== 'object') return {};
  if (Array.isArray(stored)) return {};
  return stored as SavedViewsChoice;
}

/**
 * Saves the caller's saved list views, starting their row when there is none.
 *
 * @param client - a signed-in Supabase client in a staff session
 * @param userId - the caller's own user ID (RLS refuses any other)
 * @param views - every saved view, for every list
 * Errors: throws with the database's message when the save is refused (a 21st view, an empty
 *   name, outside a staff session).
 * Where it fits: Save view, Rename, Delete and its Undo.
 */
export async function saveSavedViews(
  client: AppSupabaseClient,
  userId: string,
  views: SavedViewsChoice,
): Promise<void> {
  const result = await client
    .from('staff_preferences')
    .upsert({ user_id: userId, saved_views: views }, { onConflict: 'user_id' });
  if (result.error !== null) throw new Error(result.error.message);
}
