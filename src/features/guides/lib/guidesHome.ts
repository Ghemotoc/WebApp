/**
 * guidesHome: which icon an area card shows on the Guides home (NEWLOOK-4d, board A11 of the
 * website new look). Which guides go under "New this month" is in src/lib/guideOrder.ts, because
 * the page server needs that rule too.
 *
 * Who calls it: GuideAreaCards. A pure function, tested in guidesHome.test.ts.
 */
import type { GuideAreaIconName } from '@/schemas/guides';

import type { GuideAreaEntry } from './arrangeGuides';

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
