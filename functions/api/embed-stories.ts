/**
 * Cloudflare Pages Function at /api/embed-stories: renews the meaning vectors of stories whose
 * title, blurb or genres changed (SEARCH-2d).
 *
 * The logic lives in server/meaning-search.ts. The database calls this address itself (pg_cron
 * and pg_net, every 10 minutes, run_meaning_worker()) with the worker key, and only while the
 * semantic_search switch is on. This file hands it what only Cloudflare has, set by hand in
 * Cloudflare → Workers & Pages → the Pages project → Settings (GO-LIVE list):
 * - the Workers AI binding, named AI;
 * - MEANING_WORKER_KEY: the same value as the Vault secret meaning_worker_key;
 * - VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY: the database, as the front end reads it.
 */
import { handleEmbedStories, type MeaningAi } from '../../server/meaning-search';

/** What Cloudflare passes to a Pages Function; only these parts are used. */
interface PagesContext {
  request: Request;
  env: {
    AI?: MeaningAi;
    MEANING_WORKER_KEY?: string;
    VITE_SUPABASE_URL?: string;
    VITE_SUPABASE_ANON_KEY?: string;
  };
}

/**
 * Answers POST /api/embed-stories.
 *
 * @param context - Cloudflare's request context
 * @returns { saved } as JSON, or an error status (see handleEmbedStories)
 */
export const onRequestPost = (context: PagesContext): Promise<Response> => {
  const { env } = context;
  return handleEmbedStories(context.request, {
    supabaseUrl: env.VITE_SUPABASE_URL ?? '',
    anonKey: env.VITE_SUPABASE_ANON_KEY ?? '',
    workerKey: env.MEANING_WORKER_KEY,
    ai: env.AI,
  });
};
