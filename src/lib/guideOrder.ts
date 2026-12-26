/**
 * The order of the writing guides and the few the Guides home picks out (GUIDES-2, NEWLOOK-4d;
 * moved here from the guides feature in S1-E5-35, part 2).
 *
 * Why here: the page server writes the same links into the first HTML as the screen shows, so both
 * read one set of rules. The types say only what the rules need, so the server can hand over rows
 * it hasn't checked in full.
 * The rules: areas by staff's "order" (the "home" entry holds the Guides home page's own words and
 * is not an area); guides by their area's place, then their own "order", then their address; a
 * guide whose area is not live is left out, because its address would lead nowhere.
 * Who calls it: src/features/guides/lib/ (arrangeGuides.ts, guidesHome.ts) and
 * server/guide-links.ts. What it calls: nothing.
 */

/** The address of the entry that holds the Guides home page's own title and line. */
export const guidesHomeAreaKey = 'home';

/** How many staff picks "Start here" shows: board A11 draws two cards side by side. */
export const startHereMost = 2;

/** How many guides "New this month" lists at most (board A11 draws two, in two columns). */
export const newThisMonthMost = 4;

/** The parts of an area the order needs. */
export interface OrderedArea {
  entryKey: string;
  content: { order: number };
}

/** The parts of a guide the order needs. */
export interface OrderedGuide {
  entryKey: string;
  content: { area: string; order: number };
}

/**
 * Compares two entries by their "order", then by their address, so the order never changes
 * between two reads.
 */
function byOrderThenKey(first: OrderedArea, second: OrderedArea): number {
  if (first.content.order !== second.content.order) {
    return first.content.order - second.content.order;
  }
  return first.entryKey.localeCompare(second.entryKey);
}

/**
 * The areas in staff's order.
 *
 * @param areas - the live area entries
 * @returns the areas, without the home page's own entry
 */
export function areasInOrder<Area extends OrderedArea>(areas: readonly Area[]): Area[] {
  return areas.filter((area) => area.entryKey !== guidesHomeAreaKey).sort(byOrderThenKey);
}

/**
 * The guides area by area.
 *
 * @param guides - the live guides
 * @param areas - the areas in their order (areasInOrder())
 * @returns the guides whose area is live, in the pages' order
 */
export function guidesInOrder<Guide extends OrderedGuide>(
  guides: readonly Guide[],
  areas: readonly OrderedArea[],
): Guide[] {
  // Step 1: each area's place in the order, so the guides can follow it.
  const areaPlace = new Map(areas.map((area, index) => [area.entryKey, index]));
  // Step 2: only guides in a live area, area by area, then by their own order.
  return guides
    .filter((guide) => areaPlace.has(guide.content.area))
    .sort((first, second) => {
      const areaDifference =
        (areaPlace.get(first.content.area) ?? 0) - (areaPlace.get(second.content.area) ?? 0);
      return areaDifference !== 0 ? areaDifference : byOrderThenKey(first, second);
    });
}

/**
 * The guides staff picked for one place in the app (GUIDES-5), in the Guides pages' order.
 *
 * @param guides - the live guides in their order
 * @param place - the place, such as "guides_home" (GuidePickPlace in src/schemas/guides.ts)
 * @param count - how many at most
 * @returns the picked guides
 */
export function guidesPickedFor<Guide extends { content: { picks: readonly string[] } }>(
  guides: readonly Guide[],
  place: string,
  count: number,
): Guide[] {
  return guides.filter((guide) => guide.content.picks.includes(place)).slice(0, count);
}

/**
 * The guides that went live this calendar month, newest first: the version on show came out on or
 * after the 1st (its "show from" day). The CMS keeps no first-published day, so a guide staff
 * changed and published again this month counts as new too (docs/board-fixes.md).
 *
 * @param guides - the live guides
 * @param today - today's date, so tests can fix it
 * @returns up to newThisMonthMost guides
 */
export function newThisMonth<Guide extends { entryKey: string; showFrom: string }>(
  guides: readonly Guide[],
  today: Date,
): Guide[] {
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
