/**
 * Reads which Guides page an address asks for, from the part after "guides/" (stories GUIDES-2
 * and GUIDES-3).
 *
 * Why it exists: the router lists the Guides as one entry, "guides/*" (GuidesRoutes), so the list
 * of pages in every reader's first script stays small (e2e/reader-performance.spec.ts, S1-E4-01b).
 * The rest of the address is read here instead of by nested routes, whose code would ship in that
 * first script too.
 * Who calls it: GuidesRoutes. What it calls: nothing.
 */

/** The Guides page an address asks for, with its keys. */
export type GuidesPageChoice =
  | { page: 'home' }
  | { page: 'author'; authorKey: string }
  | { page: 'area'; areaKey: string }
  | { page: 'guide'; areaKey: string; guideKey: string };

/**
 * Picks the Guides page from the rest of the address.
 *
 * @param splat - the part after "guides/", such as "start/how-to-start-a-story"; may be empty
 * @returns the page and its keys, or null for an address no Guides page has
 */
export function guidesPageOf(splat: string): GuidesPageChoice | null {
  // Step 1: the parts of the address, without empty ones from a closing slash.
  const parts = splat.split('/').filter((part) => part !== '');
  const [first, second] = parts;
  // Step 2: the Guides home, an author ("authors" is never an area's address), an area or a guide.
  if (first === undefined) return { page: 'home' };
  if (parts.length > 2) return null;
  if (first === 'authors')
    return second === undefined ? null : { page: 'author', authorKey: second };
  if (second === undefined) return { page: 'area', areaKey: first };
  return { page: 'guide', areaKey: first, guideKey: second };
}
