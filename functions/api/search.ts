/**
 * Cloudflare Pages Function at /api/search: the meaning vector of what a reader typed in search
 * (SEARCH-2d). The search page calls it only while the semantic_search switch is on.
 *
 * The logic lives in server/meaning-search.ts. This file hands it the Workers AI binding, set by
 * hand in Cloudflare → Workers & Pages → the Pages project → Settings → Bindings → Workers AI,
 * named AI (GO-LIVE list). Without it the answer is 204 and the page searches by words alone.
 * The query is never logged, stored or cached (CLAUDE.md rule 12).
 */
import { handleMeaningQuery, type MeaningAi } from '../../server/meaning-search';

/** What Cloudflare passes to a Pages Function; only these parts are used. */
interface PagesContext {
  request: Request;
  env: { AI?: MeaningAi };
}

/**
 * Answers GET /api/search?q=….
 *
 * @param context - Cloudflare's request context
 * @returns see handleMeaningQuery
 */
export const onRequestGet = (context: PagesContext): Promise<Response> =>
  handleMeaningQuery(context.request, context.env.AI);
