/**
 * useCopyProtection: turns off right-click, copy, cut and dragging text out on one element
 * (story S1-E4-06a; decided 16 Oct 2026, late evening, Q35). Shared by the chapter text
 * (ProtectedChapterText) and the recipe reader (COOK-2b), so a recipe is protected like any
 * writer's text.
 *
 * It never sets `user-select: none`: readers can still select text, screen readers still read
 * it, and zoom is untouched (WCAG 2.2). This makes copying harder; it can't stop screenshots
 * (Q9: never promise "can't be copied"). A public-domain classic copies freely (CLASSIC-COPY).
 * Who calls it: ProtectedChapterText and recipe/RecipeChapter.
 */
import { useEffect, type RefObject } from 'react';

/** The browser events this turns off. */
const blockedEvents = ['contextmenu', 'copy', 'cut', 'dragstart'] as const;

/**
 * Stops the browser's own handling of the event, except inside a paragraph's comment thread
 * (S1-E6-06): those are readers' words and their own comment box.
 */
function preventDefault(event: Event) {
  const target = event.target instanceof Element ? event.target : null;
  if (target?.closest('[data-paragraph-thread]') != null) return;
  event.preventDefault();
}

/**
 * Adds the listeners while the element is on screen.
 *
 * @param elementRef - the element to protect
 * @param allowCopy - true for a public-domain classic: nothing is turned off
 */
export function useCopyProtection(
  elementRef: RefObject<HTMLElement | null>,
  allowCopy: boolean,
): void {
  // Native listeners rather than JSX handlers: they only cancel the browser's defaults and add
  // nothing to click or focus, so the element stays plain and non-interactive.
  useEffect(() => {
    const element = elementRef.current;
    if (element === null || allowCopy) return;
    for (const eventName of blockedEvents) element.addEventListener(eventName, preventDefault);
    return () => {
      for (const eventName of blockedEvents) element.removeEventListener(eventName, preventDefault);
    };
  }, [elementRef, allowCopy]);
}
