/**
 * Cloudflare Pages Function for a saved-search page with two filters, "/discover/<a>/<b>"
 * ("/discover/poetry/sad", "/discover/romance/sad"; SAVED-1, Robert, 17 Dec 2026: every filtered
 * Discover result has a fixed address of its own). Cloudflare answers the more specific
 * "/discover/c/…", "/discover/g/…", "/discover/m/…" and "/discover/t/…" functions first; any other
 * two-part address under /discover ("/discover/all/popular") comes here and, being no saved
 * search, goes out unchanged.
 *
 * The logic lives in server/list-page-head.ts (with server/saved-search-head.ts), shared with
 * local development and the tests: the page's title, description, canonical link, noindex for an
 * empty one and the first HTML's words and story links, all from the database.
 * Settings: VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY, the same public values the app is built
 * with (see functions/s/[[path]].ts). Without them the page goes out unchanged.
 */
import { fetchListPageHead, handleListPage } from '../../../server/list-page-head';
import { openLanguagesOf } from '../../../server/open-languages';
import { withPageSearchOverride } from '../../../server/page-search-override';
import { withSecurityHeaders } from '../../../server/security-headers';
import { cloudflareStartData } from '../../../server/start-data';

/** What Cloudflare passes to a Pages Function; only these parts are used. */
interface PagesContext {
  request: Request;
  env: {
    /** The site's static files (dist/), served by Cloudflare. */
    ASSETS: { fetch: (request: Request) => Promise<Response> };
    VITE_SUPABASE_URL?: string;
    VITE_SUPABASE_ANON_KEY?: string;
  };
}

/**
 * Answers GET for the page.
 *
 * @param context - Cloudflare's request context
 * @returns the app's page with the list's search and share tags
 */
export const onRequestGet = async (context: PagesContext): Promise<Response> => {
  // S1-E5-35: the list's stories start loading now; the page's links and the first screen's
  // answers go out with its last lines.
  const { settings, intoPage } = cloudflareStartData(context);
  // SEO-META-1: staff's own search words over the automatic ones, read at the same time.
  const answer = withPageSearchOverride(
    context.request,
    settings,
    handleListPage(context.request, {
      // The app's index.html, the page every address of the single-page app starts from.
      fetchIndexHtml: () =>
        context.env.ASSETS.fetch(new Request(new URL('/', context.request.url))),
      // S1-E18-02: the languages with a page of their own.
      findOpenLanguages: () => openLanguagesOf(settings),
      findHead: (address) => fetchListPageHead(settings, address),
    }),
  );
  // The security headers (QA-1c): Cloudflare's _headers file doesn't reach a function's answer.
  return withSecurityHeaders(await intoPage(answer), context.env.VITE_SUPABASE_URL ?? '');
};
