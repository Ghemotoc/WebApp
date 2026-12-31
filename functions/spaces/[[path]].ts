/**
 * Cloudflare Pages Function for every address under /spaces/ (GROWTH-4; Robert, 26 Nov 2026,
 * 19:48 UTC: "Private spaces and classes are not indexable and uncrawlable. But fully public
 * spaces can be crawlable and indexable").
 *
 * Cloudflare runs every file under functions/ next to the built site; [[path]] matches /spaces/ and
 * everything below it. The logic lives in server/space-head.ts, shared with local development and
 * the tests: for a space's page or one of its threads it asks space_search_head() whether the
 * space is fully public, and adds noindex when it isn't, plus the drawn link card (NEWLOOK-13b). The list at
 * /spaces gets its title and words from server/app-page-head.ts (S1-E11-58). Every other address
 * goes out unchanged. The app then starts in the browser as on any other address.
 * Settings: VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY, the same public values the app is built
 * with (see functions/s/[[path]].ts). Without them a space's page goes out as noindex.
 */
import { handleAppPage, parseAppPageAddress } from '../../server/app-page-head';
import { withPageSearchOverride } from '../../server/page-search-override';
import { cloudflareStartData } from '../../server/start-data';
import { fetchSpaceHead, handleSpacePage } from '../../server/space-head';
import { openLanguagesOf } from '../../server/open-languages';
import { withSecurityHeaders } from '../../server/security-headers';
import { pageReadLimit } from '../../server/page-read';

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
 * Answers GET /spaces/….
 *
 * @param context - Cloudflare's request context
 * @returns the app's page, with noindex for a space that isn't fully public
 */
export const onRequestGet = async (context: PagesContext): Promise<Response> => {
  // The app's index.html, the page every address of the single-page app starts from.
  const fetchIndexHtml = () =>
    context.env.ASSETS.fetch(new Request(new URL('/', context.request.url)));
  // The list of spaces has a title and words of its own (S1-E11-58).
  if (parseAppPageAddress(new URL(context.request.url).pathname) === 'spaces') {
    // The first screen's reads go out with the page (SPEED-2), and staff's own search words, when
    // they wrote some, go over the automatic ones (SEO-META-1), as in functions/classics.ts.
    const { settings, intoPage } = cloudflareStartData(context);
    const list = withPageSearchOverride(
      context.request,
      settings,
      handleAppPage(context.request, {
        fetchIndexHtml,
        // The languages a link may ask its preview for.
        findOpenLanguages: () => openLanguagesOf(settings),
      }),
    );
    return withSecurityHeaders(await intoPage(list), context.env.VITE_SUPABASE_URL ?? '');
  }
  const settings = {
    supabaseUrl: context.env.VITE_SUPABASE_URL ?? '',
    anonKey: context.env.VITE_SUPABASE_ANON_KEY ?? '',
    giveUp: pageReadLimit(),
  };
  const answer = await handleSpacePage(context.request, {
    fetchIndexHtml,
    findHead: (spaceSlug, threadNumber) => fetchSpaceHead(settings, spaceSlug, threadNumber),
    // S1-E18-35: the languages a link may ask its preview for.
    findOpenLanguages: () => openLanguagesOf(settings),
  });
  // The security headers (QA-1c): Cloudflare's _headers file doesn't reach a function's answer.
  return withSecurityHeaders(answer, context.env.VITE_SUPABASE_URL ?? '');
};
