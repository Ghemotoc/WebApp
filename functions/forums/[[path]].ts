/**
 * Cloudflare Pages Function for every address under /forums/ (GROWTH-4; Robert, 26 Nov 2026,
 * 19:48 UTC: "Private spaces and classes are not indexable and uncrawlable. But fully public
 * spaces can be crawlable and indexable").
 *
 * Cloudflare runs every file under functions/ next to the built site; [[path]] matches /forums/ and
 * everything below it. The logic lives in server/space-head.ts, shared with local development and
 * the tests: for a space's page or one of its threads it asks space_search_head() whether the
 * space is fully public, and adds noindex when it isn't, plus the drawn link card (NEWLOOK-13b). The forums' list at "/forums" itself gets
 * its title, description, canonical link and heading from server/app-page-head.ts (SEO-FIX-2).
 * A staff forum and its threads get theirs from server/forum-head.ts (S1-E18-40).
 * Every other address (the search, "Start a thread") goes out unchanged. The app then starts in the browser as on any other address.
 * Settings: VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY, the same public values the app is built
 * with (see functions/s/[[path]].ts). Without them a space's page goes out as noindex.
 */
import { handleAppPage, parseAppPageAddress } from '../../server/app-page-head';
import { fetchForumHead, handleForumPage, parseForumAddress } from '../../server/forum-head';
import { fetchSpaceHead, handleSpacePage } from '../../server/space-head';
import { openLanguagesOf } from '../../server/open-languages';
import { withPageSearchOverride } from '../../server/page-search-override';
import { withSecurityHeaders } from '../../server/security-headers';
import { pageReadLimit } from '../../server/page-read';
import { cloudflareStartData } from '../../server/start-data';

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
 * Answers GET /forums/….
 *
 * @param context - Cloudflare's request context
 * @returns the app's page: the forums' list with its search tags, noindex for a space that isn't
 *   fully public
 */
export const onRequestGet = async (context: PagesContext): Promise<Response> => {
  // The app's index.html, the page every address of the single-page app starts from.
  const fetchIndexHtml = () =>
    context.env.ASSETS.fetch(new Request(new URL('/', context.request.url)));
  // Step 1: the forums' list has search and share tags of its own (SEO-FIX-2).
  if (parseAppPageAddress(new URL(context.request.url).pathname) !== null) {
    // SPEED-2: the first screen's reads start now and go out with the page.
    const { settings, intoPage } = cloudflareStartData(context);
    // SEO-META-1: staff's own search words over the automatic ones, read at the same time.
    const page = handleAppPage(context.request, {
      fetchIndexHtml,
      // S1-E18-02: the languages with a page of their own.
      findOpenLanguages: () => openLanguagesOf(settings),
    });
    const listAnswer = await intoPage(withPageSearchOverride(context.request, settings, page));
    return withSecurityHeaders(listAnswer, context.env.VITE_SUPABASE_URL ?? '');
  }
  const settings = {
    supabaseUrl: context.env.VITE_SUPABASE_URL ?? '',
    anonKey: context.env.VITE_SUPABASE_ANON_KEY ?? '',
    giveUp: pageReadLimit(),
  };
  // S1-E18-35: the languages a link may ask its preview for.
  const findOpenLanguages = () => openLanguagesOf(settings);
  // Step 2: a staff forum or a thread in it: its own name, line and picture (S1-E18-40).
  if (parseForumAddress(new URL(context.request.url).pathname) !== null) {
    const forumAnswer = await handleForumPage(context.request, {
      fetchIndexHtml,
      findHead: (address, language) => fetchForumHead(settings, address, language),
      findOpenLanguages,
    });
    return withSecurityHeaders(forumAnswer, context.env.VITE_SUPABASE_URL ?? '');
  }
  // Step 3: a space's thread, noindex unless the space is fully public (GROWTH-4).
  const answer = await handleSpacePage(context.request, {
    fetchIndexHtml,
    findHead: (spaceSlug, threadNumber) => fetchSpaceHead(settings, spaceSlug, threadNumber),
    findOpenLanguages,
  });
  // The security headers (QA-1c): Cloudflare's _headers file doesn't reach a function's answer.
  return withSecurityHeaders(answer, context.env.VITE_SUPABASE_URL ?? '');
};
