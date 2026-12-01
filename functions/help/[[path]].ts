/**
 * Cloudflare Pages Function for every address under /help (story S1-E11-37; bundle SEO-1b).
 *
 * [[path]] matches /help and everything below it. A help page at /help/<address> gets its search
 * and share tags from server/website-head.ts (the live page of the visitor's market, or noindex
 * for an unknown address); the help centre itself at /help goes out as it is.
 * A help page that became a writing guide forwards to it with a 301 first (GUIDES-6,
 * server/guide-forwards.ts).
 * Settings: VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY, as functions/index.ts.
 */
import { movedHelpPageForward } from '../../server/guide-forwards';
import { withSecurityHeaders } from '../../server/security-headers';
import { websitePageAnswer, type WebsitePagesContext } from '../../server/website-head-function';

/**
 * Answers GET /help….
 *
 * @param context - Cloudflare's request context
 * @returns the app's page, with the help page's search and share tags where there is one
 */
export const onRequestGet = async (context: WebsitePagesContext): Promise<Response> => {
  // Step 1: a moved page forwards for good; everything else is the page with its tags.
  const answer = movedHelpPageForward(context.request) ?? (await websitePageAnswer(context));
  // Step 2: the security headers (QA-1c): Cloudflare's _headers file doesn't reach a function's
  // answer.
  return withSecurityHeaders(answer, context.env.VITE_SUPABASE_URL ?? '');
};
