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
 * search and share tags; an app page with no address in this language forwards to its plain one,
 * and any other address is a 404 with the app's page (S1-E1-13).
 * Who calls it: functions/<language or country>/[[path]].ts. What it calls:
 * src/lib/websitePlace.ts, server/guide-forwards.ts, server/landing-preview.ts, server/missing-page.ts and
 * server/website-head-function.ts.
 */
import { movedPageForward } from './guide-forwards.ts';
import { fetchLandingPreview, handleLandingLink, parseLandingAddress } from './landing-preview.ts';
import { withSecurityHeaders } from './security-headers.ts';
import { cloudflareStartData } from './start-data.ts';
import { englishAddressForward, olderAddressForward } from '../src/lib/websitePlace';
import { missingPageAnswer, plainPageLocation } from './missing-page.ts';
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
  // "/en/guides" forwards to "/guides" the same way, because English has no prefix (S1-E11-62).
  const newerPath = olderAddressForward(pathname) ?? englishAddressForward(pathname);
  if (newerPath !== null) {
    const { search } = new URL(context.request.url);
    return new Response(null, { status: 301, headers: { Location: `${newerPath}${search}` } });
  }
  // Step 1b: a help page that became a writing guide, or a guide that joined another one, forwards
  // to it for good (GUIDES-6, S1-E11-69).
  const forward = movedPageForward(context.request);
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
  // Step 4: a page of the app that has no address in this language ("/ro/classics") forwards to its
  // plain address (S1-E1-13). For now, not for good (302): browsers keep a 301, and such a page
  // may get a Romanian address of its own later. The language goes along in the query, so the
  // link's preview and the page itself keep it (S1-E18-40, S1-E18-44).
  const plainLocation = plainPageLocation(new URL(context.request.url));
  if (plainLocation !== null) {
    return new Response(null, { status: 302, headers: { Location: plainLocation } });
  }
  // Step 5: no page at all: the app with a 404, so search engines leave the address out.
  return unknownAddressAnswer(await fetchIndexHtml());
}

/**
 * The app's page for an address nothing lives at, as a 404 (S1-E1-13).
 *
 * @param page - index.html as Cloudflare serves it
 * @returns the 404 answer; the page as it is when it didn't load
 */
async function unknownAddressAnswer(page: Response): Promise<Response> {
  if (!page.ok) return page;
  const headers = new Headers(page.headers);
  headers.set('Content-Type', 'text/html; charset=utf-8');
  // The page's text changes, so the static file's length and version tag no longer apply.
  headers.delete('Content-Length');
  headers.delete('ETag');
  return missingPageAnswer(await page.text(), headers);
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
