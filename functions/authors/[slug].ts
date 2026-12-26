/**
 * Cloudflare Pages Function for a classic writer's page at "/authors/<slug>" (S1-E5-17).
 *
 * The logic lives in server/author-head.ts, shared with local development and the tests: it takes
 * the app's index.html and writes the page's title, description, links to the other languages,
 * structured data, biography and works into it. The app then starts in the browser as on any other
 * address, with the page's data already in it (server/start-data.ts). The same page in another
 * language ("/ro/authors/ion-creanga") comes through server/language-pages-function.ts.
 */
import { fetchAuthorHead, handleAuthorPage } from '../../server/author-head';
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
 * Answers GET /authors/<slug>.
 *
 * @param context - Cloudflare's request context
 * @returns the app's page with the writer's search and share tags
 */
export const onRequestGet = async (context: PagesContext): Promise<Response> => {
  // SPEED-2: the first screen's reads start now and go out with the page.
  const { settings, intoPage } = cloudflareStartData(context);
  // SEO-META-1: staff's own search title and description, when they wrote some, over the
  // automatic ones; read at the same time as the page is built.
  const answer = withPageSearchOverride(
    context.request,
    settings,
    handleAuthorPage(context.request, {
      // The app's index.html, the page every address of the single-page app starts from.
      fetchIndexHtml: () =>
        context.env.ASSETS.fetch(new Request(new URL('/', context.request.url))),
      // S1-E18-02: the languages with a page of their own.
      findOpenLanguages: () => openLanguagesOf(settings),
      findHead: (slug, language) => fetchAuthorHead(settings, slug, language),
    }),
  );
  // The security headers (QA-1c): Cloudflare's _headers file doesn't reach a function's answer.
  return withSecurityHeaders(await intoPage(answer), context.env.VITE_SUPABASE_URL ?? '');
};
