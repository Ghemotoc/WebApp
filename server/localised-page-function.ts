/**
 * The Cloudflare Pages Function behind every website address that starts with a language, such as
 * "/ro/help/raportare" or "/sv", and behind the older addresses that started with a country and
 * language ("/se/sv/help"), which now forward for good (LANG-1; Robert, 17 Dec 2026, replacing
 * LOCALISE-1 of 11 Nov 2026).
 *
 * Why one file per first part: Cloudflare only runs a function for the addresses its file name
 * matches. A file named for a language ("functions/sv/[[path]].ts") matches "/sv/…" and nothing
 * else, so the rest of the site (the app's pages and files) never passes through a function. The
 * country files (functions/se, functions/gb and the rest) stay only so older addresses forward.
 * Each file only re-exports onRequestGet from here (docs/code-tour.md, "Website addresses").
 * What it does: an older "/<country>/<language>/…" address forwards with a 301 to its new address;
 * a help page that became a writing guide forwards there with a 301 (GUIDES-6); a landing page
 * ("/ro/c/<name>") gets its link preview; the home page, a help page and the guides get their
 * search and share tags; any other address goes out as the app's page, unchanged.
 * Who calls it: functions/<language or country>/[[path]].ts. What it calls:
 * src/lib/websitePlace.ts, server/guide-forwards.ts, server/landing-preview.ts and
 * server/website-head-function.ts.
 */
import { movedHelpPageForward } from './guide-forwards.ts';
import { fetchLandingPreview, handleLandingLink, parseLandingAddress } from './landing-preview.ts';
import { withSecurityHeaders } from './security-headers.ts';
import { cloudflareStartData } from './start-data.ts';
import { olderAddressForward } from '../src/lib/websitePlace';
import { parseWebsiteAddress } from './website-head.ts';
import { websitePageAnswer, type WebsitePagesContext } from './website-head-function.ts';

/**
 * Builds the answer for one address under a language (or an older country address).
 *
 * @param context - Cloudflare's request context
 * @returns the app's page, with tags where the address is a website page
 */
async function localisedAnswer(context: WebsitePagesContext): Promise<Response> {
  const { pathname } = new URL(context.request.url);
  // The app's index.html, the page every address of the single-page app starts from.
  const fetchIndexHtml = () =>
    context.env.ASSETS.fetch(new Request(new URL('/', context.request.url)));
  // Step 1: an older "/<country>/<language>/…" address forwards for good to the address that
  // names only its language (LANG-1), keeping the query, so nothing already indexed is lost.
  const newerPath = olderAddressForward(pathname);
  if (newerPath !== null) {
    const { search } = new URL(context.request.url);
    return new Response(null, { status: 301, headers: { Location: `${newerPath}${search}` } });
  }
  // Step 1b: a help page that became a writing guide forwards to it for good (GUIDES-6).
  const forward = movedHelpPageForward(context.request);
  if (forward !== null) return forward;
  // Step 2: a landing page has a link preview of its own (S1-E11-14).
  if (parseLandingAddress(pathname) !== null) {
    // SPEED-2: the first screen's reads start now and go out with the page.
    const { settings, intoPage } = cloudflareStartData(context);
    const answer = handleLandingLink(context.request, {
      fetchIndexHtml,
      findPreview: (slug, language) => fetchLandingPreview(settings, slug, language),
    });
    return intoPage(answer);
  }
  // Step 3: the home page, help pages and the writing guides get their search and share tags
  // (S1-E11-37; GUIDES-2).
  if (parseWebsiteAddress(pathname) !== null) return websitePageAnswer(context);
  // Step 4: anything else (the help centre, an unknown address) is the app's page as it is.
  return fetchIndexHtml();
}

/**
 * Answers GET /<language>/… and the older GET /<country>/….
 *
 * @param context - Cloudflare's request context
 * @returns the answer with the security headers
 */
export const onRequestGet = async (context: WebsitePagesContext): Promise<Response> => {
  // The security headers (QA-1c): Cloudflare's _headers file doesn't reach a function's answer.
  return withSecurityHeaders(await localisedAnswer(context), context.env.VITE_SUPABASE_URL ?? '');
};
