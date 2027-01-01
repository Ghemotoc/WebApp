/**
 * Puts the focus in a chapter's row once the list is drawn again after a change (story S1-E3-31).
 *
 * Who calls it: ReviewStep, with the wish from useReview.
 */
import { useEffect, useRef } from 'react';

import type { FocusWish } from './useReview';

/**
 * Follows the wish.
 *
 * @param wish - the row and its control; a new object each time, also for the same row
 * @returns the ref for the list
 */
export function useRowFocus(wish: FocusWish | null) {
  const listRef = useRef<HTMLOListElement>(null);
  useEffect(() => {
    if (wish === null) return;
    const row = listRef.current?.querySelector(`[data-chapter="${wish.id}"]`);
    const selector = wish.control === 'split' ? '[data-split]' : 'button';
    Array.from(row?.querySelectorAll<HTMLElement>(selector) ?? [])
      .at(-1)
      ?.focus();
  }, [wish]);
  return listRef;
}
