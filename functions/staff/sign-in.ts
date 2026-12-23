/**
 * Cloudflare Pages Function for the staff sign-in page at "/staff/sign-in" (bundle LINKCARDS-V88).
 *
 * Cloudflare runs every file under functions/ next to the built site; staff/sign-in.ts matches
 * "/staff/sign-in" only, so the rest of the staff site is served as before. The logic lives in
 * server/join-head.ts, shared with local development and the tests: it takes the app's index.html
 * and writes the page's title and description (Robert, 12 Dec 2026) and noindex into it, with no
 * share picture: the staff site is for the team only, never for search results. The app then
 * starts in the browser as on any other address.
 * Settings: VITE_SUPABASE_URL, for the security headers; the page reads nothing from the database.
 */
import { handleJoinPage, joinHeadHostFor } from '../../server/join-head';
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
 * Answers GET /staff/sign-in.
 *
 * @param context - Cloudflare's request context
 * @returns the app's page with its title, description and noindex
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
  const answer = await handleJoinPage(context.request, joinHeadHostFor(settings, fetchIndexHtml));
  // The security headers (QA-1c): Cloudflare's _headers file doesn't reach a function's answer.
  return withSecurityHeaders(answer, context.env.VITE_SUPABASE_URL ?? '');
};
