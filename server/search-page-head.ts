/**
 * Search and share words for the Search page at /search (bundle FOOTER-SEO-1, part 2; the SEO
 * thread's copy, approved by Robert on 19 Dec 2026).
 *
 * Why it exists: /search went out as the bare app page, the product's name as its only title and
 * no description. This handler writes the title "Search free stories, poems and classics · <name>",
 * the description, a canonical link to the plain /search and the page's heading into the first
 * HTML. A results page (/search?q=…) says "noindex, follow" (SEO doc: "Search result pages with a
 * query stay out of the index, so only the plain Search page is listed"), so endless result pages
 * never fill the index while the stories they link to are still found.
 * Search has no Romanian address of its own (LANG-2 gave one only to Discover, its lists, the
 * forums and Contact us), so its words are English, the plain address's language.
 * Who calls it: functions/search.ts on Cloudflare Pages, and server/pages-functions-plugin.ts
 * locally.
 * What it calls: src/lib/pageHeadWords.ts for the words and server/plain-page-head.ts to write
 * them. It reads no database, so it can't fail on one.
 * Never logged: the request, the visitor or the words searched for (CLAUDE.md rule 12).
 */
import { searchPageHeadWords } from '../src/lib/pageHeadWords';
import { pageWithHead, readIndexPage, type PlainPageHead } from './plain-page-head.ts';

/** What the handler needs from its host (Cloudflare or the local plugin). */
export interface SearchPageHost {
  /** The app's index.html as the host would serve it. */
  fetchIndexHtml: () => Promise<Response>;
}

/** The page's one address; the canonical link always points here. */
const SEARCH_PATH = '/search';

/**
 * Whether a path is the Search page.
 *
 * @param pathname - the request's path, for example "/search" or "/search/"
 * @returns true for /search exactly; its result groups (/search/stories) keep their own handling
 */
export function isSearchPageAddress(pathname: string): boolean {
  return pathname.replace(/\/+$/, '') === SEARCH_PATH;
}

/**
 * Search's head.
 *
 * @param siteName - the site's name from index.html
 * @param hasQuery - true for a results page (/search?q=…)
 * @returns the head: listed without a query, "noindex, follow" with one
 */
export function searchPageHead(siteName: string, hasQuery: boolean): PlainPageHead {
  const words = searchPageHeadWords('en', siteName);
  return {
    title: words.title,
    description: words.description,
    language: 'en',
    robots: hasQuery ? 'noindex, follow' : 'index',
    visible: { heading: words.heading, paragraphs: [words.description] },
  };
}

/**
 * Answers a request for /search with the app's page and its head.
 *
 * @param request - the incoming GET request
 * @param host - how to read index.html
 * @returns the page with its head; any other address, or an index.html that didn't load, goes out
 *   unchanged
 */
export async function handleSearchPage(request: Request, host: SearchPageHost): Promise<Response> {
  // Step 1: the page itself; anything but /search goes out as it is.
  const page = await host.fetchIndexHtml();
  const url = new URL(request.url);
  if (!isSearchPageAddress(url.pathname)) return page;
  const read = await readIndexPage(page);
  if (read === null) return page;
  // Step 2: the head; an empty "q" is the plain page, as the screen treats it.
  const hasQuery = (url.searchParams.get('q') ?? '').trim() !== '';
  return pageWithHead(read.html, searchPageHead(read.siteName, hasQuery), {
    canonicalUrl: `${url.origin}${SEARCH_PATH}`,
    siteName: read.siteName,
    status: page.status,
    headers: page.headers,
  });
}
