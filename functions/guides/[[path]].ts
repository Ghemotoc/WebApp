/**
 * Cloudflare Pages Function for every address under the older /guides (story GUIDES-2).
 *
 * [[path]] matches /guides and everything below it. The page gets its search and share tags from
 * server/website-head.ts (via server/guide-head.ts) at the visitor's country and language, with
 * the canonical address carrying that place, as for the older /help addresses; the app then moves
 * the visitor there (WebsiteForward).
 * Settings: VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY, as functions/index.ts.
 */
import { withSecurityHeaders } from '../../server/security-headers';
import { websitePageAnswer, type WebsitePagesContext } from '../../server/website-head-function';

/**
 * Answers GET /guides….
 *
 * @param context - Cloudflare's request context
 * @returns the app's page, with the guides page's search and share tags where there is one
 */
export const onRequestGet = async (context: WebsitePagesContext): Promise<Response> => {
  // The security headers (QA-1c): Cloudflare's _headers file doesn't reach a function's answer.
  return withSecurityHeaders(await websitePageAnswer(context), context.env.VITE_SUPABASE_URL ?? '');
};
