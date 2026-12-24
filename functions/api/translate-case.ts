/**
 * Cloudflare Pages Function at /api/translate-case: the Translate button of a case page (story
 * S1-E18-04, part 2).
 *
 * The logic lives in server/translate-case.ts, shared with local development and the tests; this file
 * hands it what only Cloudflare has (Workers & Pages → the Pages project → Settings):
 * - the Workers AI binding, named AI, set up for the search already. Without it the answer is 503;
 * - VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY: the database, as the front end reads it.
 * There is no service key here. While the switch case_translation is off the database refuses every call,
 * so no text reaches the service.
 */
import { translatorWithWorkersAi, type TranslationAi } from '../../server/case-translator';
import { handleTranslateCase } from '../../server/translate-case';

/** What Cloudflare passes to a Pages Function; only these parts are used. */
interface PagesContext {
  request: Request;
  env: {
    AI?: TranslationAi;
    VITE_SUPABASE_URL?: string;
    VITE_SUPABASE_ANON_KEY?: string;
  };
}

/**
 * Answers POST /api/translate-case.
 *
 * @param context - Cloudflare's request context
 * @returns what handleTranslateCase() answers
 */
export const onRequest = (context: PagesContext): Promise<Response> => {
  const { env } = context;
  return handleTranslateCase(context.request, {
    supabaseUrl: env.VITE_SUPABASE_URL ?? '',
    anonKey: env.VITE_SUPABASE_ANON_KEY ?? '',
    translate: env.AI === undefined ? undefined : translatorWithWorkersAi(env.AI),
  });
};
