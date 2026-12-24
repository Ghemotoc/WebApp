/**
 * useFooterColourPastTheEnd: pulled past its end on an iPhone, the page goes on in the footer's
 * colour (S1-E11-108; Robert, 24 Dec 2026, 13:10 UTC: "I would like the rest of the page at the
 * bottom to take the color of the footer").
 *
 * Why it exists: when a page is pulled past its top or its bottom, Safari fills the space with one
 * colour, the background of <html>. The top must keep the page's colour and the bottom needs the
 * footer's, so <html> changes colour while the footer is on screen. Nothing else changes on the
 * page, because #root paints the page's own colour over <html> (src/styles/index.css, which also
 * holds the rule for the attribute set here).
 * Who uses it: FooterSocialLinks, the part of the Footer that loads later. What it calls: the window's scroll and resize events and a ResizeObserver.
 */
import { useEffect, type RefObject } from 'react';

/** The attribute on <html> that src/styles/index.css reads. */
export const PAGE_END_ATTRIBUTE = 'data-page-end';

/**
 * Whether the space past the page's edge belongs to the footer.
 *
 * @param footerTop - the footer's top edge on screen, in px
 * @param windowHeight - the window's height, in px
 * @param scrolledBy - how far the page is scrolled, in px; negative while the top is pulled down
 * @returns true when the footer is on screen and the page has left its top
 */
export function isAtPageEnd(footerTop: number, windowHeight: number, scrolledBy: number): boolean {
  // On a short page the footer is on screen from the start. At the top the page's colour wins, so
  // pulling the page down never shows the footer's colour above the header.
  return scrolledBy > 0 && footerTop < windowHeight;
}

/**
 * Keeps the attribute on <html> in step with the scrolling while the footer is on the page, and
 * takes it away when the footer goes.
 *
 * @param footerRef - the footer's element
 * Errors: none; before the footer is drawn it does nothing.
 */
export function useFooterColourPastTheEnd(footerRef: RefObject<HTMLElement | null>): void {
  useEffect(() => {
    const root = document.documentElement;

    /** Sets or clears the attribute for where the page is now. */
    const check = () => {
      const footer = footerRef.current;
      if (footer === null) return;
      const footerTop = footer.getBoundingClientRect().top;
      root.toggleAttribute(
        PAGE_END_ATTRIBUTE,
        isAtPageEnd(footerTop, window.innerHeight, window.scrollY),
      );
    };

    // Step 1: where the page is now, then on every scroll and every change of the window.
    check();
    window.addEventListener('scroll', check, { passive: true });
    window.addEventListener('resize', check);
    // Step 2: text or pictures that arrive late move the footer without a scroll (older test
    // browsers have no ResizeObserver).
    const pageWatcher = typeof ResizeObserver === 'undefined' ? null : new ResizeObserver(check);
    pageWatcher?.observe(document.body);
    return () => {
      window.removeEventListener('scroll', check);
      window.removeEventListener('resize', check);
      pageWatcher?.disconnect();
      root.removeAttribute(PAGE_END_ATTRIBUTE);
    };
  }, [footerRef]);
}
