/**
 * Cloudflare Pages Function for a legal page, "/legal/<document>" (bundle SEO-FIX-5), and through
 * server/language-pages-function.ts its page in every other language, such as, "/ro/legal/<document>" (S1-E14-10).
 *
 * The logic lives in server/legal-head.ts, shared with local development and the tests: it takes
 * the app's index.html and writes the document's title, description, canonical link and its
 * published text as plain words into it, so search engines that never run JavaScript read the
 * terms, the privacy notice and the guidelines. The app then starts in the browser as on any
 * other address.
 * Settings: VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY, the same public values the app is built
 * with (see functions/s/[[path]].ts). Without them the page goes out unchanged. The VITE_BRAND_*
 * values, when set, change the operator's name, address and emails in the text.
 */
import { readBrand, type BrandEnvironment } from '../../src/config/brand';
import { fetchLegalHead, handleLegalPage } from '../../server/legal-head';
import { openLanguagesOf } from '../../server/open-languages';
import { withPageSearchOverride } from '../../server/page-search-override';
import { withSecurityHeaders } from '../../server/security-headers';
import { pageReadLimit } from '../../server/page-read';

/** What Cloudflare passes to a Pages Function; only these parts are used. */
interface PagesContext {
  request: Request;
  env: BrandEnvironment & {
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
 * @returns the app's page with the document's search and share tags and words
 */
export const onRequestGet = async (context: PagesContext): Promise<Response> => {
  const settings = {
    supabaseUrl: context.env.VITE_SUPABASE_URL ?? '',
    anonKey: context.env.VITE_SUPABASE_ANON_KEY ?? '',
    giveUp: pageReadLimit(),
  };
  // SEO-META-1: staff's own search words over the automatic ones, read at the same time.
  const answer = await withPageSearchOverride(
    context.request,
    settings,
    handleLegalPage(context.request, {
      // The app's index.html, the page every address of the single-page app starts from.
      fetchIndexHtml: () =>
        context.env.ASSETS.fetch(new Request(new URL('/', context.request.url))),
      // S1-E18-02: the languages with a page of their own.
      findOpenLanguages: () => openLanguagesOf(settings),
      findHead: (slug, language) => fetchLegalHead(settings, slug, language),
      brand: readBrand(context.env),
    }),
  );
  // The security headers (QA-1c): Cloudflare's _headers file doesn't reach a function's answer.
  return withSecurityHeaders(answer, context.env.VITE_SUPABASE_URL ?? '');
};
