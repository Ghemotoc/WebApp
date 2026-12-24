/**
 * Cloudflare Pages Function for a series page at "/series/<slug>" (bundle FOOTER-SEO-1, part 2).
 *
 * Cloudflare runs every file under functions/ next to the built site; [[path]] matches /series/
 * and everything below it. The logic lives in server/series-head.ts, shared with local development
 * and the tests: it takes the app's index.html, asks public_series() what a visitor who isn't
 * logged in may see, and writes the series' title, description, canonical link, share tags and
 * books into the page, or noindex when visitors may not see it. The app then starts in the browser
 * as on any other address.
 * Settings: VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY, the same public values the app is built
 * with. Without them the page goes out without tags.
 */
import { openLanguagesOf } from '../../server/open-languages';
import { fetchSeriesHead, handleSeriesPage } from '../../server/series-head';
import { withSecurityHeaders } from '../../server/security-headers';
import { pageReadLimit } from '../../server/page-read';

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
 * Answers GET /series/….
 *
 * @param context - Cloudflare's request context
 * @returns the app's page with the series' search and share tags
 */
export const onRequestGet = async (context: PagesContext): Promise<Response> => {
  const settings = {
    supabaseUrl: context.env.VITE_SUPABASE_URL ?? '',
    anonKey: context.env.VITE_SUPABASE_ANON_KEY ?? '',
    giveUp: pageReadLimit(),
  };
  const answer = await handleSeriesPage(context.request, {
    // The app's index.html, the page every address of the single-page app starts from.
    fetchIndexHtml: () => context.env.ASSETS.fetch(new Request(new URL('/', context.request.url))),
    findHead: (seriesSlug) => fetchSeriesHead(settings, seriesSlug),
    // S1-E18-35: the languages a link may ask its preview for.
    findOpenLanguages: () => openLanguagesOf(settings),
  });
  // The security headers (QA-1c): Cloudflare's _headers file doesn't reach a function's answer.
  return withSecurityHeaders(answer, context.env.VITE_SUPABASE_URL ?? '');
};
