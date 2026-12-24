/**
 * Cloudflare Pages Function for /api/account-copy/picture: the address of one chapter picture of a
 * banned person's data copy (S1-E13-10).
 *
 * The logic lives in server/account-copy-picture.ts, shared with local development and the tests; this
 * file hands it VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY. There is no service key here.
 */
import { handleAccountCopyPicture } from '../../../server/account-copy-picture';

/** What Cloudflare passes to a Pages Function; only these parts are used. */
interface PagesContext {
  request: Request;
  env: { VITE_SUPABASE_URL?: string; VITE_SUPABASE_ANON_KEY?: string };
}

/**
 * Answers POST /api/account-copy/picture.
 *
 * @param context - Cloudflare's request context
 * @returns what handleAccountCopyPicture() answers
 */
export const onRequest = (context: PagesContext): Promise<Response> =>
  handleAccountCopyPicture(context.request, {
    supabaseUrl: context.env.VITE_SUPABASE_URL ?? '',
    anonKey: context.env.VITE_SUPABASE_ANON_KEY ?? '',
  });
