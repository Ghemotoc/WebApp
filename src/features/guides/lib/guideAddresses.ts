/**
 * The writing guides' addresses, without the country and language in front (story GUIDES-2).
 *
 * Who calls it: the Guides pages, the cards that link to a guide, and (GUIDES-5) the hub and the
 * home page. WebsiteLink (or useWebsiteLink) puts the visitor's "/<country>/<language>" in front,
 * as for Help (LOCALISE-1). The same shapes are read on the server by server/guide-head.ts and
 * listed in the sitemap by sitemap_entries().
 */

/** The Guides home page. */
export const guidesHomePath = '/guides';

/**
 * One area's page, such as "/guides/characters".
 *
 * @param areaKey - the area's address
 * @returns the path
 */
export function guideAreaPath(areaKey: string): string {
  return `${guidesHomePath}/${areaKey}`;
}

/**
 * One guide's page, under its area: "/guides/start/how-to-start-a-story".
 *
 * @param areaKey - the address of the guide's area
 * @param guideKey - the guide's address
 * @returns the path
 */
export function guidePath(areaKey: string, guideKey: string): string {
  return `${guideAreaPath(areaKey)}/${guideKey}`;
}

/**
 * One guide author's page, such as "/guides/authors/robert" (board A15). No area can take the
 * address "authors" (cms_entry_problem() in the GUIDES-1 migration), so the two never meet.
 *
 * @param authorKey - the author's address
 * @returns the path
 */
export function guideAuthorPath(authorKey: string): string {
  return `${guidesHomePath}/authors/${authorKey}`;
}

/**
 * Where a guide's exercise opens: the new-story screen with the guide's address, so
 * GuideExerciseNote shows the exercise there (GUIDES-2, "Start a draft").
 *
 * @param guideKey - the guide's address
 * @returns the path of the new-story screen
 */
export function exerciseDraftPath(guideKey: string): string {
  return `/write/new?guide=${encodeURIComponent(guideKey)}`;
}
