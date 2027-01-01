/**
 * linkSideSpace: the space inside each link of a swiping line, chosen so that one link is always cut
 * at the edge of the screen (S1-E21-11, DESIGN).
 *
 * Why: no scrollbar shows, so a cut link is the only sign that the line goes on. With one fixed
 * space, the links of some languages end just at the edge of a common phone, and the rest would
 * never be found. Who uses it: hooks/useLinkSideSpace.ts. What it calls: nothing.
 */

/** The space at each side of the words, in px, in the order they are tried: the small button's own first. */
export const linkSideSpaces = [16, 12, 20, 24] as const;

/** One of the spaces. */
export type LinkSideSpace = (typeof linkSideSpaces)[number];

/** The space before the first link and after the last one (the sheet's own padding). */
const edgeSpace = 16;
/** The space between two links. */
const spaceBetween = 8;
/** A cut link shows at least its side space and the start of its icon, and hides at least this much. */
const smallestPartShown = 24;
const smallestPartHidden = 8;

/**
 * Says whether the line shows that it goes on: everything fits, or a link is cut at the edge.
 *
 * @param linkWidths - the width of each link, in px
 * @param lineWidth - the width of the line on the screen, in px
 * @returns true when nothing is hidden without a sign
 */
function showsItsEnd(linkWidths: number[], lineWidth: number): boolean {
  let start = edgeSpace;
  for (const width of linkWidths) {
    const end = start + width;
    const isCut = start <= lineWidth - smallestPartShown && end >= lineWidth + smallestPartHidden;
    if (isCut) return true;
    start = end + spaceBetween;
  }
  // No link is cut: that is right only when the last one ends before the edge.
  return start - spaceBetween + edgeSpace <= lineWidth;
}

/**
 * Chooses the space at each side of the words.
 *
 * @param contentWidths - the width of each link's icon and words, without the space, in px
 * @param lineWidth - the width of the line on the screen, in px
 * @returns the first space that leaves a link cut, or the small button's own when none does
 */
export function linkSideSpace(contentWidths: number[], lineWidth: number): LinkSideSpace {
  const fitting = linkSideSpaces.find((space) =>
    showsItsEnd(
      contentWidths.map((width) => width + 2 * space),
      lineWidth,
    ),
  );
  return fitting ?? linkSideSpaces[0];
}
