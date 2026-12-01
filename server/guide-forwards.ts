/**
 * The 301 forwards from the help pages that became writing guides (story GUIDES-6 criterion 1:
 * "their old addresses forward with a 301").
 *
 * A permanent forward tells search engines the page moved, so the guide keeps what the help page
 * had earned. The query is kept ("?ref=…"); the place in the page ("#…") never reaches a server.
 * Who calls it: functions/help/[[path]].ts and server/localised-page-function.ts (every
 * "/<country>/<language>/…" address), before anything else. What it calls: the list of moved pages
 * in src/features/guides/lib/movedHelpPages.ts, which the app's HelpPageView reads too.
 */
import { forwardOfMovedHelpPage } from '../src/features/guides/lib/movedHelpPages.ts';

/**
 * Builds the forward for a request, when its address is a moved help page.
 *
 * @param request - the visitor's request
 * @returns a 301 to the guide at the same place, or null when the address didn't move
 */
export function movedHelpPageForward(request: Request): Response | null {
  const url = new URL(request.url);
  // Step 1: only a moved help page forwards.
  const target = forwardOfMovedHelpPage(url.pathname);
  if (target === null) return null;
  // Step 2: a permanent forward to the same site, keeping the query.
  return new Response(null, {
    status: 301,
    headers: { Location: `${target}${url.search}` },
  });
}
