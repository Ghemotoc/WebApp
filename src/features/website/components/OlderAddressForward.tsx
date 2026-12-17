/**
 * OlderAddressForward: sends an older LOCALISE-1 address ("/<country>/<language>/…", such as
 * "/se/sv/help") to the same page at its language-only address ("/sv/help"; "/help" for English)
 * (bundle LANG-1; Robert, 17 Dec 2026: addresses carry the language only, English at the plain
 * address).
 *
 * The server already answers these addresses with a permanent redirect (functions/<country>/
 * [[path]].ts), so this only runs when the app itself is asked for one (an old link inside the
 * app, or the dev server). The query and the place on the page ("#questions") are kept, and the
 * older address is replaced in the history, so Back doesn't bounce. An address that only looks
 * like an older one ("/ab/zz/…") shows "page not found".
 * Who shows it: the router, at "/:country/:language/*". What it calls: src/lib/websitePlace.ts.
 */
import { Navigate, useLocation } from 'react-router';

import { NotFoundPage } from '@/app/shell/NotFoundPage';
import { olderAddressForward } from '@/lib/websitePlace';

/**
 * Forwards to the new address, or shows "page not found".
 *
 * @returns a replace-navigation to the new address, or the not-found page
 */
export function OlderAddressForward() {
  const location = useLocation();
  // Step 1: where the older address lives now, if it is one.
  const newPath = olderAddressForward(location.pathname);
  if (newPath === null) return <NotFoundPage />;
  // Step 2: go there, keeping the query and the place on the page.
  return <Navigate to={`${newPath}${location.search}${location.hash}`} replace />;
}
