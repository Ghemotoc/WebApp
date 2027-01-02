/**
 * Cloudflare Pages Function for every address under /s/: shared stories and chapters
 * (story S1-E4-04; decided 16 Oct 2026, Q36).
 *
 * Cloudflare runs every file under functions/ next to the built site; [[path]] matches /s/ and
 * everything below it. The logic lives in server/link-preview.ts, shared with local development
 * and the tests: it takes the app's index.html, asks get_link_preview() what a visitor who isn't
 * logged in may see, and writes the Open Graph tags, the story page's JSON-LD, noindex for a
 * writer's chapter and, for a classic's chapter, its heading and text (SEO-FIX-2,
 * server/chapter-text-html.ts) and, for a book page, its title and contents (SEO-FIX-3,
 * server/book-contents-html.ts) into the page. The app then starts in the browser as on any other address.
 * A story's shared plan in Story Atlas (/s/<story>/atlas/<area>) goes to server/sample-atlas-head.ts
 * instead (FOOTER-SEO-1, part 2): "atlas" is never a chapter's code, so the two never overlap.
 * Settings: VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY, the same public values the app is built
 * with (Cloudflare → Workers & Pages → the Pages project → Settings → Variables and Secrets; Pages
 * gives them to Functions as well as to the build). Without them the page goes out without tags.
 */
import { fetchBookContents } from '../../server/book-contents-html';
import { fetchChapterBody } from '../../server/chapter-text-html';
import { fetchLinkPreview, handleSharedLink } from '../../server/link-preview';
import { askForNewPicture } from '../../server/old-link-picture';
import { openLanguagesOf } from '../../server/open-languages';
import {
  fetchSampleAtlasHead,
  handleSampleAtlasPage,
  parseSampleAtlasAddress,
} from '../../server/sample-atlas-head';
import { fetchStoryMoreLinks } from '../../server/story-more-links';
import { withSecurityHeaders } from '../../server/security-headers';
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
  /** Lets a piece of work finish after the answer went out. */
  waitUntil: (work: Promise<unknown>) => void;
}

/**
 * Answers GET /s/….
 *
 * @param context - Cloudflare's request context
 * @returns the app's page with the link preview for that story or chapter
 */
export const onRequestGet = async (context: PagesContext): Promise<Response> => {
  // SPEED-2: the first screen's reads start now and go out with the page.
  const { settings, intoPage } = cloudflareStartData(context);
  // The app's index.html, the page every address of the single-page app starts from.
  const fetchIndexHtml = () =>
    context.env.ASSETS.fetch(new Request(new URL('/', context.request.url)));
  // FOOTER-SEO-1: a story's shared plan has a head of its own.
  if (parseSampleAtlasAddress(new URL(context.request.url).pathname) !== null) {
    const atlasAnswer = await handleSampleAtlasPage(context.request, {
      fetchIndexHtml,
      findHead: (storySlug) => fetchSampleAtlasHead(settings, storySlug),
    });
    return withSecurityHeaders(atlasAnswer, context.env.VITE_SUPABASE_URL ?? '');
  }
  const answer = handleSharedLink(context.request, {
    fetchIndexHtml,
    findPreview: async (address, chooseLanguage) => {
      const preview = await fetchLinkPreview(settings, address, chooseLanguage);
      // S1-E18-67: a classic's older picture is drawn again; the page never waits for it.
      context.waitUntil(askForNewPicture(settings, preview));
      return preview;
    },
    // S1-E18-35: the languages a link may ask its preview for.
    findOpenLanguages: () => openLanguagesOf(settings),
    // A classic's chapter text, written into the first HTML (SEO-FIX-2).
    findChapterBody: (address) => fetchChapterBody(settings, address),
    // A book page's title and contents, with links to a classic's chapters (SEO-FIX-3).
    findBookContents: (storySlug) => fetchBookContents(settings, storySlug),
    // The lists the story belongs to, as links (SEO-PASS-1).
    findMoreLinks: (storySlug, language) => fetchStoryMoreLinks(settings, storySlug, language),
  });
  // The security headers (QA-1c): Cloudflare's _headers file doesn't reach a function's answer.
  return withSecurityHeaders(await intoPage(answer), context.env.VITE_SUPABASE_URL ?? '');
};
