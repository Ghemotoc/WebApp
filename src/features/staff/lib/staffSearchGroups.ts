/**
 * staffSearchGroups: puts Find anything's results into its groups, in a fixed order, and picks
 * the record an exact code opens (story S1-E11-43, criteria 2 and 3).
 *
 * Who calls it: components/StaffSearchDialog.tsx (through StaffSearchResults).
 * What it calls: api/staffSearch.ts (staffRecordHref) for each record's address.
 * Pages are the side menu's own pages the person may open, matched here on their name; every
 * other group comes from admin_staff_search(), which already limits each to 5 and to the
 * person's areas.
 */
import { staffRecordHref, type StaffSearchRecord } from '../api/staffSearch';

/** The groups, in the order the dialog shows them. */
export const staffSearchGroupNames = [
  'pages',
  'accounts',
  'cases',
  'stories',
  'tickets',
  'dataRequests',
  'appeals',
] as const;

/** One group's name, also its translation key under "search.groups". */
export type StaffSearchGroupName = (typeof staffSearchGroupNames)[number];

/** One line in the results: a link to a page or a record. */
export interface StaffSearchItem {
  key: string;
  href: string;
  label: string;
  detail: string;
  isExact: boolean;
}

/** One group with its lines. */
export interface StaffSearchGroup {
  name: StaffSearchGroupName;
  items: StaffSearchItem[];
}

/** A page the person may open, with its name already translated. */
export interface NamedStaffPage {
  href: string;
  label: string;
}

/** The most lines a group shows (criterion 2). */
const MOST_PER_GROUP = 5;

/** Which group each kind of record goes in. */
const groupOfKind: Record<string, StaffSearchGroupName> = {
  account: 'accounts',
  case: 'cases',
  story: 'stories',
  ticket: 'tickets',
  data_request: 'dataRequests',
  appeal: 'appeals',
};

/**
 * Text folded for matching: lower case, without accents, so "Setari" finds "Setări".
 *
 * @param text - any text
 * @returns the folded text
 */
function folded(text: string): string {
  return text
    .normalize('NFD')
    .replace(/\p{Diacritic}/gu, '')
    .toLowerCase();
}

/**
 * The pages whose name holds what the person typed.
 *
 * @param pages - the pages the person may open, named
 * @param query - what the person typed
 * @returns at most 5 page lines
 */
function matchingPages(pages: NamedStaffPage[], query: string): StaffSearchItem[] {
  const wanted = folded(query.trim());
  return pages
    .filter((page) => folded(page.label).includes(wanted))
    .slice(0, MOST_PER_GROUP)
    .map((page) => ({
      key: page.href,
      href: page.href,
      label: page.label,
      detail: '',
      isExact: false,
    }));
}

/**
 * Turns one record into a line, or nothing for a kind this screen can't open.
 *
 * @param record - one row from admin_staff_search()
 * @returns the line, or null
 */
function recordItem(record: StaffSearchRecord): StaffSearchItem | null {
  const href = staffRecordHref(record.kind, record.record_id);
  if (href === null) return null;
  return {
    key: `${record.kind}:${record.record_id}`,
    href,
    label: record.label,
    detail: record.detail,
    isExact: record.is_exact,
  };
}

/**
 * Groups the results, leaving out empty groups.
 *
 * @param pages - the pages the person may open, named
 * @param query - what the person typed
 * @param records - what admin_staff_search() found
 * @returns the groups with lines, in the dialog's order
 */
export function groupStaffSearchResults(
  pages: NamedStaffPage[],
  query: string,
  records: StaffSearchRecord[],
): StaffSearchGroup[] {
  // Step 1: every group starts empty, pages first.
  const groups = new Map<StaffSearchGroupName, StaffSearchItem[]>(
    staffSearchGroupNames.map((name) => [name, []]),
  );
  groups.set('pages', matchingPages(pages, query));
  // Step 2: each record into its kind's group, never more than 5 a group.
  for (const record of records) {
    const groupName = groupOfKind[record.kind];
    const item = recordItem(record);
    const list = groupName === undefined ? undefined : groups.get(groupName);
    if (item !== null && list !== undefined && list.length < MOST_PER_GROUP) list.push(item);
  }
  // Step 3: only the groups that found something.
  return staffSearchGroupNames
    .map((name) => ({ name, items: groups.get(name) ?? [] }))
    .filter((group) => group.items.length > 0);
}

/**
 * The record an exact code opens with Enter (R-2318, a user ID, a ticket number; criterion 3).
 *
 * @param groups - the grouped results
 * @returns the address of the first exact match, or null when there is none
 */
export function exactMatchHref(groups: StaffSearchGroup[]): string | null {
  for (const group of groups) {
    const exact = group.items.find((item) => item.isExact);
    if (exact !== undefined) return exact.href;
  }
  return null;
}
