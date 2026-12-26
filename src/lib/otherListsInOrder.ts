/**
 * The named lists the "Other lists" box offers, in its order (NEWLOOK-4b, board A05).
 *
 * Why a file of its own: the box on screen (src/features/discovery/lib/otherLists.ts) and the links
 * in the page's first HTML (server/page-links.ts, S1-E5-35) must name the same lists, and the server
 * can't import the discovery feature. What it calls: nothing.
 */
export const otherListsInOrder = [
  'popular',
  'updated',
  'completed',
  'rising',
  'new',
  'shared',
  'classics',
] as const;

/** How many of them the box shows (board A05 draws three). */
export const otherListsShown = 3;
