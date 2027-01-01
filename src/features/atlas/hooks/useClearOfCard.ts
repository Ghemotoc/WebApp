/**
 * useClearOfCard: keeps what the reader is on out from under the card at the bottom of the screen
 * (story S1-E17-39; WCAG 2.2, 2.4.11 Focus not obscured). The page scrolls by just the hidden part
 * when the card opens over the picked name, and when the keyboard reaches something under it.
 *
 * Who calls it: CastCard. What it calls: scrollNeededToClearBar, the tab bar's own sum.
 */
import { useEffect, type RefObject } from 'react';

import { scrollNeededToClearBar } from '@/app/shell/useFocusClearOfTabBar';

/**
 * Watches the focus while the card is open.
 *
 * @param cardRef - the card at the bottom of the screen
 * @param pickedId - the picked person's ID
 * @param isAtBottom - false while the card stands in the page's right column, where it hides nothing
 */
export function useClearOfCard(
  cardRef: RefObject<HTMLElement | null>,
  pickedId: string,
  isAtBottom: boolean,
): void {
  useEffect(() => {
    const card = cardRef.current;
    if (!isAtBottom || card === null) return undefined;
    /** Scrolls so that one thing on the page stands above the card. */
    const bringOut = (thing: Element | null) => {
      if (thing === null || card.contains(thing)) return;
      const box = thing.getBoundingClientRect();
      const cardBox = card.getBoundingClientRect();
      // Beside the card, not under it (a wide screen).
      if (box.right <= cardBox.left || box.left >= cardBox.right) return;
      const distance = scrollNeededToClearBar(box, cardBox.top);
      if (distance > 0) window.scrollBy({ top: distance });
    };
    bringOut(document.querySelector(`[data-map-person="${CSS.escape(pickedId)}"]`));
    // Only for the keyboard. A press focuses a name too, and a page that scrolls between the
    // finger's down and up loses the press.
    const onFocusIn = (event: FocusEvent) => {
      const thing = event.target instanceof Element ? event.target : null;
      if (thing?.matches(':focus-visible') === true) bringOut(thing);
    };
    document.addEventListener('focusin', onFocusIn);
    return () => document.removeEventListener('focusin', onFocusIn);
  }, [cardRef, pickedId, isAtBottom]);
}
