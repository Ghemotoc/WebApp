/**
 * The help pages that became writing guides, the guide that joined another one, and where their old
 * addresses now lead (story GUIDES-6; spec "Guides", "Moving what exists": "their old addresses
 * forward"; S1-E11-69).
 *
 * The three first-story help pages (migration books_d04_first_story_guides) became Start guides in
 * migration guides6_launch_guides. The short Start guide "Show, then tell (a little)" became part of
 * the full guide "Show, don't tell" (S1-E11-69), so its help address leads there in one step.
 * Links to them live on in search results, shares and older
 * pages, so each old address forwards:
 * - on the server with a 301 (server/guide-forwards.ts, called by functions/help and the
 *   country functions), so search engines move the page's standing to the guide;
 * - in the app (HelpPageView and GuidesRoutes), for a link followed inside the app, where no server is asked.
 * This file imports nothing from the app (no "@/" paths), so the Cloudflare functions can use it.
 * Who calls it: server/guide-forwards.ts, server/sitemap.ts, HelpPageView and GuidesRoutes.
 */

/** The full guide the short "Show, then tell (a little)" became part of (S1-E11-69). */
const showAndTellPath = '/guides/scenes-and-structure/show-and-tell';

/** The old help address of each moved page, and the path of the guide it leads to. */
const movedHelpPages: ReadonlyMap<string, string> = new Map([
  ['first-story-1-first-chapter', '/guides/start/your-first-chapter'],
  ['first-story-2-show-then-tell', showAndTellPath],
  ['first-story-3-keeping-it-yours', '/guides/start/keeping-the-work-yours'],
]);

/** The path of each guide that became part of another one, and the path of that other guide. */
const movedGuides: ReadonlyMap<string, string> = new Map([
  ['/guides/start/show-then-tell', showAndTellPath],
]);

/**
 * Says where a moved help page's address leads now.
 *
 * @param helpKey - the help page's address, the part after "/help/"
 * @returns the guide's path without a place ("/guides/start/your-first-chapter"), or null when
 *   the help page did not move
 */
export function guidePathOfMovedHelpPage(helpKey: string): string | null {
  return movedHelpPages.get(helpKey) ?? null;
}

/**
 * Says where the address of a guide leads now that it is part of another guide (S1-E11-69).
 *
 * @param areaKey - the area in the old address, for example "start"
 * @param guideKey - the guide in the old address, for example "show-then-tell"
 * @returns the other guide's path without a place, or null when the guide did not move
 */
export function guidePathOfMovedGuide(areaKey: string, guideKey: string): string | null {
  return movedGuides.get(`/guides/${areaKey}/${guideKey}`) ?? null;
}

/**
 * Finds the forward for a whole address, with or without the country and language in front:
 * "/help/first-story-1-first-chapter", "/ro/guides/start/show-then-tell" and
 * "/ro/en/help/first-story-1-first-chapter/".
 *
 * @param pathname - the address's path
 * @returns the guide's path at the same place ("/ro/en/guides/start/your-first-chapter"), or null
 *   when the address is neither a moved help page nor a moved guide
 */
export function forwardOfMovedPage(pathname: string): string | null {
  // Step 1: an optional language in front ("/ro", LANG-1) or an older "/<country>/<language>"
  // (two letters, then two or three), then the page.
  const match = /^((?:\/[a-z]{2}(?:\/[a-z]{2,3})?)?)(\/(?:help|guides)\/.*?)\/?$/.exec(pathname);
  if (match === null) return null;
  const [, place = '', page = ''] = match;
  // Step 2: only a moved page forwards; every other help page and guide stays where it is.
  const guidePath = page.startsWith('/help/')
    ? guidePathOfMovedHelpPage(page.slice('/help/'.length))
    : (movedGuides.get(page) ?? null);
  return guidePath === null ? null : `${place}${guidePath}`;
}
