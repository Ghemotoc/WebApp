/**
 * The help pages that became writing guides, and where their old addresses now lead (story
 * GUIDES-6; spec "Guides", "Moving what exists": "their old addresses forward").
 *
 * The three first-story help pages (migration books_d04_first_story_guides) became Start guides in
 * migration guides6_launch_guides. Links to them live on in search results, shares and older
 * pages, so each old address forwards to its guide:
 * - on the server with a 301 (server/guide-forwards.ts, called by functions/help and the
 *   country functions), so search engines move the page's standing to the guide;
 * - in the app (HelpPageView), for a link followed inside the app, where no server is asked.
 * This file imports nothing from the app (no "@/" paths), so the Cloudflare functions can use it.
 * Who calls it: server/guide-forwards.ts and HelpPageView.
 */

/** The old help address of each moved page, and the guide it became (always in Start). */
const movedHelpPages: Readonly<Record<string, string>> = {
  'first-story-1-first-chapter': 'your-first-chapter',
  'first-story-2-show-then-tell': 'show-then-tell',
  'first-story-3-keeping-it-yours': 'keeping-the-work-yours',
};

/** The area the moved pages joined. */
const movedPagesArea = 'start';

/**
 * Says where a moved help page's address leads now.
 *
 * @param helpKey - the help page's address, the part after "/help/"
 * @returns the guide's path without a place ("/guides/start/your-first-chapter"), or null when
 *   the help page did not move
 */
export function guidePathOfMovedHelpPage(helpKey: string): string | null {
  const guideKey = movedHelpPages[helpKey];
  if (guideKey === undefined) return null;
  return `/guides/${movedPagesArea}/${guideKey}`;
}

/**
 * Finds the forward for a whole address, with or without the country and language in front:
 * "/help/first-story-1-first-chapter" and "/ro/en/help/first-story-1-first-chapter/".
 *
 * @param pathname - the address's path
 * @returns the guide's path at the same place ("/ro/en/guides/start/your-first-chapter"), or null
 *   when the address isn't a moved help page
 */
export function forwardOfMovedHelpPage(pathname: string): string | null {
  // Step 1: an optional language in front ("/ro", LANG-1) or an older "/<country>/<language>"
  // (two letters, then two or three), then the page.
  const match = /^((?:\/[a-z]{2}(?:\/[a-z]{2,3})?)?)\/help\/([^/]+)\/?$/.exec(pathname);
  if (match === null) return null;
  const [, place, helpKey] = match;
  // Step 2: only a moved page forwards; every other help page stays where it is.
  const guidePath = guidePathOfMovedHelpPage(helpKey ?? '');
  return guidePath === null ? null : `${place ?? ''}${guidePath}`;
}
