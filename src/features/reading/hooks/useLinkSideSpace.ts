/**
 * useLinkSideSpace: measures a line of links that swipes on a phone and chooses the space inside them,
 * so that one link is always cut at the edge (S1-E21-11; the rule is in lib/linkSideSpace.ts).
 *
 * Who uses it: ContentsWorldLinks. What it calls: linkSideSpace.
 */
import { useLayoutEffect, useState, type RefObject } from 'react';

import { linkSideSpace, linkSideSpaces, type LinkSideSpace } from '../lib/linkSideSpace';

/**
 * Reads the width of a link's icon and words, without the space at its sides.
 *
 * @param link - the link
 * @returns the width in px
 */
function contentWidth(link: HTMLElement): number {
  const style = getComputedStyle(link);
  const sides = parseFloat(style.paddingLeft) + parseFloat(style.paddingRight);
  return link.getBoundingClientRect().width - sides;
}

/**
 * Chooses the space, and chooses again when the screen turns or the words change their size (a
 * font that arrives late, larger text).
 *
 * @param list - the list that holds the links
 * @returns the space at each side of a link's words, in px; the usual one while the lines wrap
 */
export function useLinkSideSpace(list: RefObject<HTMLElement | null>): LinkSideSpace {
  const [space, setSpace] = useState<LinkSideSpace>(linkSideSpaces[0]);
  useLayoutEffect(() => {
    const element = list.current;
    // A test without a real browser has no ResizeObserver: the usual space stays.
    if (element === null || typeof ResizeObserver === 'undefined') return;
    const links = [...element.querySelectorAll('a')];
    function measure(line: HTMLElement) {
      // From 600 px the links wrap, so none has to be cut.
      const isSwiping = getComputedStyle(line).overflowX === 'auto';
      setSpace(
        isSwiping ? linkSideSpace(links.map(contentWidth), line.clientWidth) : linkSideSpaces[0],
      );
    }
    // The observer also calls once at the start. It watches the size of the words, not the space
    // around them, so a new space never starts it again.
    const observer = new ResizeObserver(() => measure(element));
    [element, ...links].forEach((watched) => observer.observe(watched));
    return () => observer.disconnect();
  }, [list]);
  return space;
}
