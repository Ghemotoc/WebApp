/**
 * The side menu's group numbers (story S1-E11-41, STAFF-1; staff redesign approved by Robert,
 * 27 Nov 2026).
 *
 * Who calls it: hooks/useStaffDashboard.ts (useStaffMenuCounts), for StaffSideMenu.
 * Where the numbers come from: the same staff_dashboard() answer as the home page tiles, so the
 * menu costs no extra database call. That function already leaves out every area the person may
 * not open, so a group only ever counts work this person may act on (criterion 2).
 * What it calls next: nothing; it only adds numbers up.
 */
import type { Json } from '@/lib/database.types';

import type { StaffMenuGroup } from '../staffAreas';

import { numberOrNull, objectOf } from './marchNumbers';

/** One group's number in the side menu. */
export interface StaffMenuGroupCount {
  /** How many items wait in the group for this person; 0 shows no number. */
  count: number;
  /** True while a removal order is open: the group opens and its number turns to the warning colour. */
  isWarning: boolean;
}

/** The numbers by group; a group with nothing to count is left out. */
export type StaffMenuCounts = Partial<Record<StaffMenuGroup, StaffMenuGroupCount>>;

/** Where one waiting number sits in staff_dashboard()'s answer. */
interface WaitingSource {
  section: string;
  field: string;
}

/**
 * Which of the dashboard's numbers are "items waiting" for each group (criterion 2). Only work a
 * person can pick up counts: overdue reports are already inside "waiting", and the sign-up and
 * log numbers are not work items, so Content, Website and System show no number today.
 */
const waitingSourcesByGroup: Record<StaffMenuGroup, WaitingSource[]> = {
  safety: [
    { section: 'moderation', field: 'waiting' },
    { section: 'moderation', field: 'pictures' },
    { section: 'appeals', field: 'open' },
  ],
  people: [
    { section: 'schools', field: 'teacherChecks' },
    { section: 'dataRequests', field: 'open' },
    { section: 'supportTickets', field: 'open' },
    { section: 'waitlist', field: 'waiting' },
  ],
  content: [],
  community: [],
  website: [],
  system: [],
};

/**
 * Reads one number from the answer.
 *
 * @param answer - staff_dashboard()'s answer, as an object
 * @param source - where the number sits
 * @returns the number, or 0 when the area is left out (the person may not open it)
 */
function waitingNumber(answer: Record<string, Json | undefined>, source: WaitingSource): number {
  return numberOrNull(objectOf(answer[source.section])[source.field]) ?? 0;
}

/**
 * How many safeguarding cases wait for someone else: the person may not open them, but can fetch a
 * colleague who can (S1-E10-20). Only the number, never which.
 *
 * @param answer - the JSON the database returned
 * @returns the number; 0 for safeguarding staff, who see the cases themselves
 */
export function safeguardingWaitingFromAnswer(answer: Json): number {
  return waitingNumber(objectOf(answer), { section: 'moderation', field: 'safeguardingWaiting' });
}

/**
 * Turns staff_dashboard()'s answer into one number per side menu group.
 *
 * @param answer - the JSON the database returned
 * @returns the numbers by group; groups with nothing waiting are left out
 */
export function menuCountsFromAnswer(answer: Json): StaffMenuCounts {
  const sections = objectOf(answer);
  // Step 1: an open removal order makes the Safety group urgent (criterion 6; S1-E10-09: one hour).
  const openRemovalOrders = numberOrNull(objectOf(sections.moderation).removalOrders) ?? 0;
  const counts: StaffMenuCounts = {};
  for (const [group, sources] of Object.entries(waitingSourcesByGroup)) {
    // Step 2: add up the group's waiting numbers.
    const count = sources.reduce((sum, source) => sum + waitingNumber(sections, source), 0);
    const isWarning = group === 'safety' && openRemovalOrders > 0;
    // Step 3: keep only groups with something to show.
    if (count > 0 || isWarning) counts[group as StaffMenuGroup] = { count, isWarning };
  }
  return counts;
}
