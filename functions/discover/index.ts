/**
 * Cloudflare Pages Function for Discover at "/discover" (bundle SEO-FIX-2).
 *
 * Cloudflare runs every file under functions/ next to the built site; discover/index.ts matches
 * "/discover" only, so a category or list below it ("/discover/c/poezie") goes out as the app's
 * page, untouched. The logic lives in server/app-page-head.ts, shared with local development and
 * the tests: it takes the app's index.html and writes the page's title, description, canonical
 * link, share tags and heading into it. The app then starts in the browser as on any other
 * address. It reads no database, so it needs no settings beyond the security headers'.
 */
import { handleAppPage } from '../../server/app-page-head';
import { openLanguagesOf } from '../../server/open-languages';
import { withPageSearchOverride } from '../../server/page-search-override';
import { withSecurityHeaders } from '../../server/security-headers';
import { cloudflareStartData } from '../../server/start-data';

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
 * Answers GET /discover.
 *
 * @param context - Cloudflare's request context
 * @returns the app's page with Discover's search and share tags
 */
export const onRequestGet = async (context: PagesContext): Promise<Response> => {
  // SPEED-2: the first screen's reads start now and go out with the page.
  const { settings, intoPage } = cloudflareStartData(context);
  // SEO-META-1: staff's own search title and description, when they wrote some, over the
  // automatic ones; read at the same time as the page is built.
  const answer = withPageSearchOverride(
    context.request,
    settings,
    handleAppPage(context.request, {
      // The app's index.html, the page every address of the single-page app starts from.
      fetchIndexHtml: () =>
        context.env.ASSETS.fetch(new Request(new URL('/', context.request.url))),
      // S1-E18-02: the languages with a page of their own.
      findOpenLanguages: () => openLanguagesOf(settings),
    }),
  );
  // The security headers (QA-1c): Cloudflare's _headers file doesn't reach a function's answer.
  return withSecurityHeaders(await intoPage(answer), context.env.VITE_SUPABASE_URL ?? '');
};
