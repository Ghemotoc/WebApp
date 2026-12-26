/**
 * Cloudflare Pages Function for a named story list: GET /discover/all/<list>, such as
 * /discover/all/classics (S1-E5-35, 26 Dec 2026).
 *
 * Who calls it: a browser or a crawler that opens a list's address, with or without "?page=3";
 * functions/<language>/[[path]].ts sends the same pages in the other languages here
 * (server/language-pages-function.ts).
 * What it calls: server/shelf-list-head.ts for the title and the words, and server/start-data.ts
 * for the list's stories and links.
 * Set-up: the same public settings as the other pages (VITE_SUPABASE_URL and
 * VITE_SUPABASE_ANON_KEY). Without them the page goes out with its words and no stories.
 */
import { openLanguagesOf } from '../../../server/open-languages';
import { withPageSearchOverride } from '../../../server/page-search-override';
import { withSecurityHeaders } from '../../../server/security-headers';
import { handleShelfList } from '../../../server/shelf-list-head';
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
 * Answers GET for a named list.
 *
 * @param context - Cloudflare's request context
 * @returns the app's page with the list's search and share tags, its links and its first stories
 */
export const onRequestGet = async (context: PagesContext): Promise<Response> => {
  // The list's stories start loading now and go out with the page.
  const { settings, intoPage } = cloudflareStartData(context);
  // SEO-META-1: staff's own search title and description, when they wrote some, over the
  // automatic ones; read at the same time as the page is built.
  const answer = withPageSearchOverride(
    context.request,
    settings,
    handleShelfList(context.request, {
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
