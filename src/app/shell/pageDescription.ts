/**
 * pageDescription: the page's <meta name="description"> once the app runs (bundle FOOTER-SEO-1,
 * part 2; Robert, 19 Dec 2026: "fill EVERY page's metadata", the SEO doc's fallback rule: a page
 * with no description of its own takes its footer summary).
 *
 * Why it exists: the server writes a description into the first HTML of the public pages it
 * knows (story pages, landing pages, Search, series…). Every other page went out with none, so a
 * search engine that runs the page's script found nothing. Now the footer's summary, which the
 * SEO thread wrote for each kind of page, becomes that page's description, and the server's own
 * words stay on the page they were written for.
 * Who calls it: FooterPageSummary (lazy, with the summary it shows). Story pages and the reader
 * never draw that summary, so they keep the server's description.
 * What it calls: the document's head only.
 */

/** The page the visitor arrived on and the server's description for it, or null for none. */
export interface ArrivalPage {
  pathname: string;
  description: string | null;
}

/** "/ro/help/" and "/ro/help" are the same page. */
function samePage(first: string, second: string): boolean {
  const withoutSlash = (pathname: string) =>
    pathname.length > 1 ? pathname.replace(/\/+$/, '') : pathname;
  return withoutSlash(first) === withoutSlash(second);
}

/**
 * Picks the description for the page shown now.
 *
 * @param pathname - the page shown now
 * @param summary - the footer's summary for it
 * @param arrival - the page the visitor arrived on and the server's description for it
 * @returns the server's description on the arrival page when it had one, else the summary
 */
export function descriptionToShow(pathname: string, summary: string, arrival: ArrivalPage): string {
  const serverWords = arrival.description?.trim() ?? '';
  if (serverWords !== '' && samePage(pathname, arrival.pathname)) return serverWords;
  return summary;
}

/**
 * Writes the description into the page's one <meta name="description">, adding the tag when the
 * page has none. Never adds a second tag (search engines read the first and may flag the page).
 *
 * @param description - the words to show; an empty text changes nothing
 */
export function showPageDescription(description: string): void {
  const words = description.trim();
  if (words === '') return;
  let tag = document.head.querySelector('meta[name="description"]');
  if (tag === null) {
    tag = document.createElement('meta');
    tag.setAttribute('name', 'description');
    document.head.append(tag);
  }
  if (tag.getAttribute('content') !== words) tag.setAttribute('content', words);
}
