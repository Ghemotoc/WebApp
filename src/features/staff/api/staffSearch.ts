/**
 * Find anything: the staff search box's calls to the database (story S1-E11-43, STAFF-1; staff
 * redesign approved by Robert, 27 Nov 2026).
 *
 * Who calls it: hooks/useStaffSearch.ts, for components/StaffSearchDialog.tsx.
 * What it calls next: admin_staff_search() (the records the caller may open that match, at most 5
 * per group; an email search is masked and logged) and admin_staff_recent_records() (the caller's
 * last opened records with labels), both in …_s1_e11_43_find_anything.sql.
 */
import type { Database } from '@/lib/database.types';
import type { AppSupabaseClient } from '@/lib/supabase';

/** One record the search found, as the database returns it. */
export type StaffSearchRecord =
  Database['public']['Functions']['admin_staff_search']['Returns'][number];

/** One recent record, as the database returns it (the same fields, never an exact code). */
export type StaffRecentRecord =
  Database['public']['Functions']['admin_staff_recent_records']['Returns'][number];

/** Where each kind of record opens. An appeal has no page of its own: the Appeals list holds it. */
const recordPages: Record<string, (recordId: string) => string> = {
  account: (recordId) => `/staff/users/${recordId}`,
  case: (recordId) => `/staff/moderation/cases/${recordId}`,
  story: (recordId) => `/staff/stories/${recordId}`,
  ticket: (recordId) => `/staff/support/${recordId}`,
  data_request: (recordId) => `/staff/data-requests/${recordId}`,
  mail: (recordId) => `/staff/moderator-mail/${recordId}`,
  appeal: () => '/staff/appeals',
};

/**
 * The address a record opens at.
 *
 * @param kind - the record's kind, as the database names it
 * @param recordId - what the record's page takes in its address
 * @returns the staff address, or null for a kind this screen doesn't know
 */
export function staffRecordHref(kind: string, recordId: string): string | null {
  const page = recordPages[kind];
  if (page === undefined) return null;
  return page(encodeURIComponent(recordId));
}

/**
 * Searches every kind of record the caller may open.
 *
 * @param client - the shared Supabase client
 * @param query - what the person typed (the database finds nothing under 2 characters)
 * @returns the matches, grouped by kind in the order the database gives them
 * Errors: throws when the database refuses (not staff, no staff session) or can't be reached.
 */
export async function searchStaffRecords(
  client: AppSupabaseClient,
  query: string,
): Promise<StaffSearchRecord[]> {
  const result = await client.rpc('admin_staff_search', { query });
  if (result.error !== null) throw new Error(result.error.message);
  return result.data;
}

/**
 * Reads the caller's recent records, newest first, with labels.
 *
 * @param client - the shared Supabase client
 * @returns the records the caller may still open (8 at most)
 * Errors: throws when the database refuses or can't be reached.
 */
export async function fetchStaffRecentRecords(
  client: AppSupabaseClient,
): Promise<StaffRecentRecord[]> {
  const result = await client.rpc('admin_staff_recent_records');
  if (result.error !== null) throw new Error(result.error.message);
  return result.data;
}
