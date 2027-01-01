/**
 * useCloseWithMap: closes the sheet at the bottom of the screen once the relationship map has left
 * the screen (story S1-E17-39). The sheet is about the map: over the rest of the page it would only
 * be in the way.
 *
 * Who calls it: CastCard. What it calls: the browser's IntersectionObserver.
 */
import { useEffect } from 'react';

/**
 * Watches the map while the sheet is open.
 *
 * @param pickedId - the picked person's ID, whose map is watched
 * @param isAtBottom - false while the card stands in the page's right column, where it stays
 * @param onAway - lets go of the person
 */
export function useCloseWithMap(pickedId: string, isAtBottom: boolean, onAway: () => void): void {
  useEffect(() => {
    const map = document
      .querySelector(`[data-map-person="${CSS.escape(pickedId)}"]`)
      ?.closest('.cast-map');
    if (!isAtBottom || !map || typeof IntersectionObserver === 'undefined') return undefined;
    const observer = new IntersectionObserver((entries) => {
      if (entries.some((entry) => !entry.isIntersecting)) onAway();
    });
    observer.observe(map);
    return () => observer.disconnect();
  }, [pickedId, isAtBottom, onAway]);
}
