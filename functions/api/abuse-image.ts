/**
 * Cloudflare Pages Function at /api/abuse-image: a moderator pressed "Sexual image of a minor"
 * (story S1-E10-18, REPORT-1).
 *
 * The logic lives in server/abuse-image.ts, shared with local development and the tests; this file
 * hands it what only Cloudflare has (Workers & Pages → the Pages project → Settings → Variables and
 * Secrets):
 * - SIGNUP_CONTEXT_SECRET: signs the file's fingerprint; the sign-up form already uses it, and the
 *   same value is in Supabase Vault as signup_context_secret, so there is nothing new to set;
 * - VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY: the database, as the front end reads it.
 * The moderator's own sign-in does the reading, saving and deleting; there is no service key here.
 */
import { handleAbuseImage } from '../../server/abuse-image';

/** What Cloudflare passes to a Pages Function; only these parts are used. */
interface PagesContext {
  request: Request;
  env: {
    SIGNUP_CONTEXT_SECRET?: string;
    VITE_SUPABASE_URL?: string;
    VITE_SUPABASE_ANON_KEY?: string;
  };
}

/**
 * Answers POST /api/abuse-image.
 *
 * @param context - Cloudflare's request context
 * @returns {} once the record is saved, or an error (see handleAbuseImage)
 */
export const onRequestPost = (context: PagesContext): Promise<Response> =>
  handleAbuseImage(context.request, {
    supabaseUrl: context.env.VITE_SUPABASE_URL ?? '',
    anonKey: context.env.VITE_SUPABASE_ANON_KEY ?? '',
    secret: context.env.SIGNUP_CONTEXT_SECRET,
  });
