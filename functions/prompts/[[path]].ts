/**
 * Cloudflare Pages Function for the writing prompts: "/prompts" and every address under it
 * (S1-E11-107; the library with its kinds, topics and prompts since S1-E11-129).
 *
 * The logic lives in server/prompts-head.ts, shared with local development and the tests: it takes
 * the app's index.html and writes the page's title, description, links to the other languages, the
 * prompts and the links to the other pages into it. The app then starts in the browser as on any
 * other address, with the page's data already in it (server/start-data.ts). The same page in
 * another language ("/ro/prompts") comes through server/language-pages-function.ts.
 */
import { openLanguagesOf } from '../../server/open-languages';
import { withPageSearchOverride } from '../../server/page-search-override';
import { fetchPromptsHead, handlePromptsPage } from '../../server/prompts-head';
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
 * Answers GET /prompts and every address under it.
 *
 * @param context - Cloudflare's request context
 * @returns the app's page with the prompts' search and share tags
 */
export const onRequestGet = async (context: PagesContext): Promise<Response> => {
  // SPEED-2: the first screen's reads start now and go out with the page.
  const { settings, intoPage } = cloudflareStartData(context);
  // SEO-META-1: staff's own search title and description win over the automatic ones.
  const answer = withPageSearchOverride(
    context.request,
    settings,
    handlePromptsPage(context.request, {
      // The app's index.html, the page every address of the single-page app starts from.
      fetchIndexHtml: () =>
        context.env.ASSETS.fetch(new Request(new URL('/', context.request.url))),
      // S1-E18-02: the languages with a page of their own.
      findOpenLanguages: () => openLanguagesOf(settings),
      findHead: (address) => fetchPromptsHead(settings, address),
    }),
  );
  // The security headers (QA-1c): Cloudflare's _headers file doesn't reach a function's answer.
  return withSecurityHeaders(await intoPage(answer), context.env.VITE_SUPABASE_URL ?? '');
};
