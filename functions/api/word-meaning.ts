/**
 * Cloudflare Pages Function at /api/word-meaning: what a word pressed in the reader means
 * (story S1-E4-18a). The logic lives in server/word-meaning.ts; this file hands it the site's own
 * word files through ASSETS. The word is never logged, stored or cached (Vera, 1 Jan 2027).
 */
import { handleWordMeaning } from '../../server/word-meaning';

/** What Cloudflare passes to a Pages Function; only these parts are used. */
interface PagesContext {
  request: Request;
  env: { ASSETS: { fetch: (request: Request) => Promise<Response> } };
}

/**
 * Answers POST /api/word-meaning.
 *
 * @param context - Cloudflare's request context
 * @returns see handleWordMeaning
 */
export const onRequestPost = (context: PagesContext): Promise<Response> =>
  handleWordMeaning(context.request, async (name) => {
    const address = new URL(`/dictionary/en/${name}.bin`, context.request.url);
    const file = await context.env.ASSETS.fetch(new Request(address));
    if (!file.ok) throw new Error('missing word file');
    return new Uint8Array(await file.arrayBuffer());
  });
