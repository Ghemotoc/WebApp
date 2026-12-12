/**
 * PageScrollRestoration: every page opens at its top (BUGS, Robert, 12 Dec 2026: "the pages
 * never go to the top when you load on them. They usually go to the end or middle").
 *
 * The site is one page app, so moving to another address kept the browser's scroll where the
 * last page left it. On every new visit (a link, or a page sending the person on) this scrolls
 * the window to the top, before the page is painted. Back and Forward are left to the browser,
 * which puts back the place it remembers; an address with a #part is left alone too, so the
 * browser can jump to that part. Pages that move to a place of their own after loading (the
 * reader's saved place) still do so, because their effects run after this one.
 * React Router's ScrollRestoration does the same and more, but costs about 1 KB in every page's
 * first load, over the budget in scripts/check-bundle-size.ts; this is a few lines.
 * Who uses it: PageGates (inside AppLayout) and StaffLayout. What it calls: React Router's
 * useLocation and useNavigationType.
 */
import { useLayoutEffect } from 'react';
import { useLocation, useNavigationType } from 'react-router';

/**
 * Renders nothing; it only resets the page's scroll when the address changes.
 *
 * @returns nothing
 */
export function PageScrollRestoration() {
  const { pathname, hash } = useLocation();
  const navigationType = useNavigationType();
  useLayoutEffect(() => {
    // Back or Forward ("POP"): the browser restores the place itself.
    if (navigationType === 'POP') return;
    // An address with a #part: the browser scrolls to that part.
    if (hash !== '') return;
    // A new page: start at the top, at once (no smooth scroll between pages).
    window.scrollTo({ top: 0, left: 0, behavior: 'instant' });
  }, [pathname, hash, navigationType]);
  return null;
}
