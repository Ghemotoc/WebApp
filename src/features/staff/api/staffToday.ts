/**
 * Reads the Today page's "Needs you" list (story S1-E11-44, STAFF-2; staff redesign approved by
 * Robert, 27 Nov 2026).
 *
 * Who calls it: hooks/useStaffToday.ts, for components/today/StaffTodayList.tsx on StaffHomePage.
 * What it calls next: staff_today() and staff_today_last_closed() (…_s1_e11_44_today.sql), which
 * answer only a live staff session and list only the areas the person may act on. No email,
 * year of birth or message text comes back.
 */
import type { AppSupabaseClient } from '@/lib/supabase';

/** The kinds of waiting item Today lists, as the database names them. */
export type TodayItemKind =
  | 'case'
  | 'picture'
  | 'mail'
  | 'appeal'
  | 'ticket'
  | 'age_check'
  | 'data_request'
  | 'teacher_check'
  /** A public notice nobody matched to an item yet (S1-E10-20). */
  | 'notice'
  /** A suspected abuse image whose police report isn't logged yet (S1-E10-18). */
  | 'police_report';

/** One waiting item. */
export interface TodayItem {
  kind: TodayItemKind;
  /** The ID or reference its page takes. */
  recordId: string;
  /** A short code ("R-000007", "#1042"), or null for a kind shown by its area alone. */
  label: string | null;
  /** A few words (a case's summary, a ticket's subject), or null. */
  detail: string | null;
  /** When it is due, or null for a queue with no deadline. */
  deadlineAt: Date | null;
  /** When it started waiting. */
  waitingSince: Date;
  /** The one action the row offers. */
  action: 'claim' | 'open';
  /** True for an open removal order, shown above the list (S1-E10-09). */
  isRemovalOrder: boolean;
}

/** Where each kind opens: its own page where it has one, else its area's list. */
const todayPages: Record<TodayItemKind, (recordId: string) => string> = {
  case: (recordId) => `/staff/moderation/cases/${recordId}`,
  picture: () => '/staff/pictures',
  mail: (recordId) => `/staff/moderator-mail/${encodeURIComponent(recordId)}`,
  appeal: () => '/staff/appeals',
  ticket: (recordId) => `/staff/support/${recordId}`,
  age_check: () => '/staff/users/age-checks',
  data_request: (recordId) => `/staff/data-requests/${recordId}`,
  teacher_check: () => '/staff/schools/teachers',
  notice: () => '/staff/moderation',
  police_report: (recordId) => `/staff/moderation/cases/${recordId}`,
};

/**
 * Says which page opens an item.
 *
 * @param item - the waiting item
 * @returns its staff address
 */
export function todayItemHref(item: Pick<TodayItem, 'kind' | 'recordId'>): string {
  return todayPages[item.kind](item.recordId);
}

/**
 * Tells whether a kind from the database is one this screen knows.
 *
 * @param kind - the kind as the database sent it
 * @returns true for a known kind
 */
function isTodayKind(kind: string): kind is TodayItemKind {
  return kind in todayPages;
}

/**
 * Reads the Needs you list.
 *
 * @param client - the shared Supabase client
 * @returns at most 50 waiting items, removal orders first, then the soonest deadline
 * Errors: throws when the database refuses (outside a staff session) or can't be reached.
 */
export async function fetchStaffToday(client: AppSupabaseClient): Promise<TodayItem[]> {
  const result = await client.rpc('staff_today');
  if (result.error !== null) throw new Error(result.error.message);
  // Step 1: keep the database's order; drop a kind a newer database added that this screen
  // doesn't know yet, instead of showing a broken row.
  const items: TodayItem[] = [];
  for (const row of result.data) {
    if (!isTodayKind(row.kind)) continue;
    // Step 2: the generated types can't see that these columns may be empty; name it here.
    const deadlineAt: string | null = row.deadline_at;
    const label: string | null = row.label;
    const detail: string | null = row.detail;
    items.push({
      kind: row.kind,
      recordId: row.record_id,
      label,
      detail,
      deadlineAt: deadlineAt === null ? null : new Date(deadlineAt),
      waitingSince: new Date(row.waiting_since),
      action: row.action === 'claim' ? 'claim' : 'open',
      isRemovalOrder: row.is_removal_order,
    });
  }
  return items;
}

/**
 * Reads when an item in the person's areas last closed, for the empty list.
 *
 * @param client - the shared Supabase client
 * @returns the time, or null when nothing ever closed
 * Errors: throws when the database refuses or can't be reached.
 */
export async function fetchTodayLastClosed(client: AppSupabaseClient): Promise<Date | null> {
  const result = await client.rpc('staff_today_last_closed');
  if (result.error !== null) throw new Error(result.error.message);
  const lastClosed: string | null = result.data;
  return lastClosed === null ? null : new Date(lastClosed);
}
