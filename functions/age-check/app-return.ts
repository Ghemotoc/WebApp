/**
 * Cloudflare Pages Function for /age-check/app-return: the page that opens the iPhone or Android app
 * again after an age check started there (story S1-E16-21).
 *
 * The logic lives in server/age-check/app-return.ts, shared with local development and the tests.
 * Every other /age-check/… address is a page of the website itself and needs no function.
 */
import { appReturnPage } from '../../server/age-check/app-return';
import { withSecurityHeaders } from '../../server/security-headers';

/** What Cloudflare passes to a Pages Function; only these parts are used. */
interface PagesContext {
  request: Request;
  env: { VITE_SUPABASE_URL?: string };
}

/**
 * Answers GET /age-check/app-return.
 *
 * @param context - Cloudflare's request context
 * @returns the page with the security headers, which Cloudflare's _headers file doesn't add here
 */
export const onRequestGet = (context: PagesContext): Response =>
  withSecurityHeaders(appReturnPage(context.request), context.env.VITE_SUPABASE_URL ?? '');
