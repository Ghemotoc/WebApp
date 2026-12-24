/**
 * Cloudflare Pages Function for the log-in page at "/sign-in" (bundle LINKCARDS-V88).
 *
 * Cloudflare runs every file under functions/ next to the built site; sign-in.ts matches
 * "/sign-in" only. The logic lives in server/join-head.ts, shared with local development and the
 * tests: it takes the app's index.html and writes the page's title and description (Robert,
 * 12 Dec 2026: every public page has a descriptive title and a description of 140 characters or
 * fewer) and the site card's share tags into it, in English. The app then starts in the browser
 * as on any other address.
 * Settings: VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY, the same public values the app is built
 * with (see functions/s/[[path]].ts). Without them the page keeps the site's share picture.
 */
import { handleJoinPage, joinHeadHostFor } from '../server/join-head';
import { openLanguagesOf } from '../server/open-languages';
import { withPageSearchOverride } from '../server/page-search-override';
import { askedPreviewLanguage } from '../server/preview-language';
import { withSecurityHeaders } from '../server/security-headers';
import { pageReadLimit } from '../server/page-read';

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
 * Answers GET /sign-in.
 *
 * @param context - Cloudflare's request context
 * @returns the app's page with its title, description and the site card's share tags
 */
export const onRequestGet = async (context: PagesContext): Promise<Response> => {
  const settings = {
    supabaseUrl: context.env.VITE_SUPABASE_URL ?? '',
    anonKey: context.env.VITE_SUPABASE_ANON_KEY ?? '',
    giveUp: pageReadLimit(),
  };
  // The app's index.html, the page every address of the single-page app starts from.
  const fetchIndexHtml = () =>
    context.env.ASSETS.fetch(new Request(new URL('/', context.request.url)));
  // S1-E18-35: the languages a link may ask its preview for.
  const joinHost = {
    ...joinHeadHostFor(settings, fetchIndexHtml),
    findOpenLanguages: () => openLanguagesOf(settings),
  };
  // SEO-META-1: staff's own search words over the automatic ones, in the page's language: English
  // (Robert, 12 Dec 2026), or the one the link asks for (S1-E18-35).
  const answer = await withPageSearchOverride(
    context.request,
    settings,
    handleJoinPage(context.request, joinHost),
    askedPreviewLanguage(new URL(context.request.url)) ?? 'en',
  );
  // The security headers (QA-1c): Cloudflare's _headers file doesn't reach a function's answer.
  return withSecurityHeaders(answer, context.env.VITE_SUPABASE_URL ?? '');
};
