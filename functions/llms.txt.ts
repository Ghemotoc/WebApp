/**
 * Cloudflare Pages Function for /llms.txt (bundle GEO-1; Robert, 15 Dec 2026).
 *
 * The logic lives in server/llms-txt.ts, shared with local development and the tests: a short
 * plain-text map of the site for AI assistants and AI search, built on request from the live CMS
 * pages, landing pages, guides and help, so the site's domain is never written into the
 * repository (CLAUDE.md: names and domains are settings).
 * Settings: VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY, the same public values the app is built
 * with (as functions/robots.txt.ts). Without them the file still goes out, with the facts and the
 * main pages only.
 */
import { databaseLlmsHost, handleLlmsTxt } from '../server/llms-txt';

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
 * Answers GET /llms.txt.
 *
 * @param context - Cloudflare's request context
 * @returns the file
 */
export const onRequestGet = async (context: PagesContext): Promise<Response> => {
  const settings = {
    supabaseUrl: context.env.VITE_SUPABASE_URL ?? '',
    anonKey: context.env.VITE_SUPABASE_ANON_KEY ?? '',
  };
  // The app's index.html carries the site's name (names are settings).
  const fetchIndexHtml = () =>
    context.env.ASSETS.fetch(new Request(new URL('/', context.request.url)));
  return handleLlmsTxt(context.request, databaseLlmsHost(settings, fetchIndexHtml));
};
