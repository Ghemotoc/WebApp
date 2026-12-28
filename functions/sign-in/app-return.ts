/**
 * Cloudflare Pages Function for /sign-in/app-return: where Google's and Apple's sign-in pages end
 * for the apps, once a phone checks our addresses (story S1-E16-12).
 *
 * The logic lives in server/app-return/sign-in-return.ts, shared with local development and the tests.
 * /sign-in itself is functions/sign-in.ts.
 */
import { signInReturnPage } from '../../server/app-return/sign-in-return';
import { withSecurityHeaders } from '../../server/security-headers';

/** What Cloudflare passes to a Pages Function; only these parts are used. */
interface PagesContext {
  request: Request;
  env: { VITE_SUPABASE_URL?: string };
}

/**
 * Answers GET /sign-in/app-return.
 *
 * @param context - Cloudflare's request context
 * @returns the page with the security headers, which Cloudflare's _headers file doesn't add here
 */
export const onRequestGet = (context: PagesContext): Response =>
  withSecurityHeaders(signInReturnPage(context.request), context.env.VITE_SUPABASE_URL ?? '');
