/**
 * Cloudflare Pages Function for the Search page at "/search" (bundle FOOTER-SEO-1, part 2).
 *
 * Cloudflare runs every file under functions/ next to the built site; search.ts matches "/search"
 * only, so a result group below it ("/search/stories") goes out as the app's page, untouched. The
 * logic lives in server/search-page-head.ts, shared with local development and the tests: it takes
 * the app's index.html and writes the page's title, description, canonical link, share tags and
 * heading into it, with "noindex, follow" on a results page (/search?q=…). The app then starts in
 * the browser as on any other address. It reads no database, so it needs no settings beyond the
 * security headers'.
 */
import { handleSearchPage } from '../server/search-page-head';
import { withSecurityHeaders } from '../server/security-headers';

/** What Cloudflare passes to a Pages Function; only these parts are used. */
interface PagesContext {
  request: Request;
  env: {
    /** The site's static files (dist/), served by Cloudflare. */
    ASSETS: { fetch: (request: Request) => Promise<Response> };
    VITE_SUPABASE_URL?: string;
  };
}

/**
 * Answers GET /search.
 *
 * @param context - Cloudflare's request context
 * @returns the app's page with Search's search and share tags
 */
export const onRequestGet = async (context: PagesContext): Promise<Response> => {
  const answer = await handleSearchPage(context.request, {
    // The app's index.html, the page every address of the single-page app starts from.
    fetchIndexHtml: () => context.env.ASSETS.fetch(new Request(new URL('/', context.request.url))),
  });
  // The security headers (QA-1c): Cloudflare's _headers file doesn't reach a function's answer.
  return withSecurityHeaders(answer, context.env.VITE_SUPABASE_URL ?? '');
};
