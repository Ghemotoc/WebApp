/**
 * guidesHome: the small rules of the Guides home's new parts (NEWLOOK-4d, board A11 of the website
 * new look): which icon an area card shows, and which guides go under "New this month".
 *
 * Who calls it: GuidesHomePage and GuideAreaCard. Pure functions, tested in guidesHome.test.ts.
 */
import type { GuideAreaIconName } from '@/schemas/guides';

import type { GuideAreaEntry, GuideEntry } from './arrangeGuides';

/**
 * The icon each launch area had on board A11, for an area saved before staff could pick one.
 * Any other area without a pick gets the open book.
 */
const launchAreaIcons: Record<string, GuideAreaIconName> = {
  start: 'spark',
  characters: 'people',
  'scenes-and-structure': 'book',
  'serial-writing': 'list',
  'poems-plays-non-fiction': 'quote',
  'edit-and-share': 'send',
};

/**
 * The icon an area's card shows: the one staff picked, else the board's for a launch area, else
 * the open book.
 *
 * @param area - the live area
 * @returns the icon's name
 */
export function areaIconOf(area: GuideAreaEntry): GuideAreaIconName {
  if (area.content.icon !== undefined) return area.content.icon;
  return launchAreaIcons[area.entryKey] ?? 'book';
}

/** How many guides "New this month" lists at most (board A11 draws two, in two columns). */
export const newThisMonthMost = 4;

/**
 * The guides that went live this calendar month, newest first: the version on show came out on or
 * after the 1st (its "show from" day). The CMS keeps no first-published day, so a guide staff
 * changed and published again this month counts as new too (docs/board-fixes.md).
 *
 * @param guides - the live guides
 * @param today - today's date, so tests can fix it
 * @returns up to newThisMonthMost guides
 */
export function newThisMonth(guides: GuideEntry[], today: Date): GuideEntry[] {
  // Step 1: the first day of this month, as the "YYYY-MM-DD" the CMS stores.
  const monthStart = `${today.getFullYear()}-${String(today.getMonth() + 1).padStart(2, '0')}-01`;
  // Step 2: the guides shown from that day on, newest first, then by address so the order holds.
  return guides
    .filter((guide) => guide.showFrom.slice(0, 10) >= monthStart)
    .sort((first, second) => {
      if (first.showFrom !== second.showFrom) return second.showFrom.localeCompare(first.showFrom);
      return first.entryKey.localeCompare(second.entryKey);
    })
    .slice(0, newThisMonthMost);
}
