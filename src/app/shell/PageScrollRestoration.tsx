/**
 * PageScrollRestoration: every page opens at its top, and Back or Forward returns to where the
 * person was (BUGS, Robert, 12 Dec 2026: "the pages never go to the top when you load on them.
 * They usually go to the end or middle").
 *
 * The site is one page app, so moving to another address keeps the browser's scroll where the
 * last page left it unless something resets it. React Router's ScrollRestoration does that: on a
 * new visit it scrolls to the top (or to the #part named in the address), and on Back or Forward
 * it puts back the place saved for that entry. Pages that move to a place of their own after
 * loading (the reader's saved place) still do so, because they run after this.
 * Who uses it: PageGates (inside AppLayout) and StaffLayout. What it calls: React Router's ScrollRestoration.
 */
import { ScrollRestoration } from 'react-router';

/**
 * Renders nothing visible; it only manages the page's scroll between addresses.
 *
 * @returns React Router's scroll manager
 */
export function PageScrollRestoration() {
  return <ScrollRestoration />;
}
