/**
 * Writes one page's search and share words into the app's index.html: the shared last step of the
 * three heads FOOTER-SEO-1 part 2 adds (server/search-page-head.ts, server/series-head.ts and
 * server/sample-atlas-head.ts).
 *
 * Why it exists: those three pages need the same few things the older heads write (a marked
 * <title>, the description, a canonical link, the share tags, <html lang>, a robots line when the
 * page stays out of search, and its heading as real text for crawlers that never run
 * JavaScript). Writing that once here keeps the three files small and alike.
 * Who calls it: the three head files above.
 * What it calls: the tag writers in server/website-head.ts and the HTML helpers in
 * server/link-preview.ts. It reads no database.
 * Never logged: the request or the visitor (CLAUDE.md rule 12).
 */
import { injectIntoHead, injectIntoRoot, siteNameOf } from './link-preview.ts';
import { withLanguageInSharedAddress } from './preview-language.ts';
import {
  visibleWordsHtml,
  websiteHeadTags,
  withLanguage,
  withMarkedTitle,
  type VisibleWords,
} from './website-head.ts';

/** What search engines may do with a page. */
export type PageRobots = 'index' | 'noindex' | 'noindex, follow';

/** One page's head, with every placeholder already filled in. */
export interface PlainPageHead {
  /** The <title> text, already fitted to 60 characters (src/lib/pageHeadWords.ts). */
  title: string;
  /** The description for search results and share cards. */
  description: string;
  /** The page's language, for <html lang>. */
  language: string;
  /** Whether the page is listed; "noindex, follow" keeps the page out but follows its links. */
  robots: PageRobots;
  /** The page's own heading and lines, written into the first HTML; null for none. */
  visible: VisibleWords | null;
}

/**
 * Reads the site's name from the app's page, so the words can name it before the head is built.
 *
 * @param page - the app's index.html as the host served it
 * @returns the page's text and the site's name, or null when the page didn't load
 */
export async function readIndexPage(
  page: Response,
): Promise<{ html: string; siteName: string } | null> {
  if (!page.ok) return null;
  const html = await page.text();
  return { html, siteName: siteNameOf(html) };
}

/**
 * The page with its head written in.
 *
 * @param html - the app's index.html, already read
 * @param head - the page's words
 * @param page - the page's canonical address (no query: no tracking codes, S1-E4-05), the site's
 *   name, the HTTP status and headers the host answered with, and the link as it was opened when its
 *   preview may name a language (S1-E18-35)
 * @returns the answer, with an X-Robots-Tag header when the page stays out of search
 */
export function pageWithHead(
  html: string,
  head: PlainPageHead,
  page: {
    canonicalUrl: string;
    siteName: string;
    status: number;
    headers: Headers;
    openedUrl?: URL;
  },
): Response {
  // Step 1: the page's text changes, so the static file's length and version tag no longer apply.
  const headers = new Headers(page.headers);
  headers.set('Content-Type', 'text/html; charset=utf-8');
  headers.delete('Content-Length');
  headers.delete('ETag');
  // Step 2: the tags the older heads write, through the same writer (canonical, description,
  // share tags, the site's share picture).
  const origin = new URL(page.canonicalUrl).origin;
  const { canonicalUrl, siteName, openedUrl } = page;
  const plainTags = websiteHeadTags(
    {
      title: head.title,
      tabTitle: head.title,
      description: head.description,
      language: head.language,
      isHidden: false,
      homeExtras: null,
    },
    { url: canonicalUrl, siteName, origin },
  );
  const tagList = [
    openedUrl === undefined
      ? plainTags
      : withLanguageInSharedAddress(plainTags, openedUrl, head.language),
  ];
  // Step 3: a page kept out of search says so in the page and in the header.
  if (head.robots !== 'index') {
    tagList.push(`<meta name="robots" content="${head.robots}">`);
    headers.set('X-Robots-Tag', head.robots);
  }
  // Step 4: the marked <title> (the app puts the site's name back on the next screen,
  // useServerHeadReset), <html lang>, the tags, and the heading as real text (GROWTH-1).
  const titled = withMarkedTitle(withLanguage(html, head.language), head.title, page.siteName);
  const withTags = injectIntoHead(titled, null, tagList.join('\n    '));
  const words = head.visible === null ? '' : visibleWordsHtml(head.visible, page.siteName);
  return new Response(injectIntoRoot(withTags, words), { status: page.status, headers });
}

/**
 * The page for an address that names nothing a visitor may see (a series or plan that isn't
 * there): unchanged, but kept out of search.
 *
 * @param html - the app's index.html, already read
 * @param page - the HTTP status and headers the host answered with
 * @returns the answer
 */
export function pageNotIndexed(html: string, page: { status: number; headers: Headers }): Response {
  const headers = new Headers(page.headers);
  headers.set('Content-Type', 'text/html; charset=utf-8');
  headers.delete('Content-Length');
  headers.delete('ETag');
  headers.set('X-Robots-Tag', 'noindex');
  const marked = injectIntoHead(html, null, '<meta name="robots" content="noindex">');
  return new Response(marked, { status: page.status, headers });
}
