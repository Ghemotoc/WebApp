/**
 * Cloudflare Pages Function for every address under the older /guides (story GUIDES-2).
 *
 * [[path]] matches /guides and everything below it. The page gets its search and share tags from
 * server/website-head.ts (via server/guide-head.ts) at the visitor's country and language, with
 * the canonical address carrying that place, as for the older /help addresses; the app then moves
 * the visitor there (WebsiteForward).
 * A guide that became part of another one forwards to it for good (S1-E11-69,
 * server/guide-forwards.ts).
 * Settings: VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY, as functions/index.ts.
 */
import { movedPageForward } from '../../server/guide-forwards';
import { withSecurityHeaders } from '../../server/security-headers';
import { websitePageAnswer, type WebsitePagesContext } from '../../server/website-head-function';

/**
 * Answers GET /guides….
 *
 * @param context - Cloudflare's request context
 * @returns the 301 of a moved guide, else the app's page, with the guides page's search and share
 *   tags where there is one
 */
export const onRequestGet = async (context: WebsitePagesContext): Promise<Response> => {
  const answer = movedPageForward(context.request) ?? (await websitePageAnswer(context));
  // The security headers (QA-1c): Cloudflare's _headers file doesn't reach a function's answer.
  return withSecurityHeaders(answer, context.env.VITE_SUPABASE_URL ?? '');
};
