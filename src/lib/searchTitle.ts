/**
 * Search titles: the text of a public page's <title>, built so search results get a title of
 * about 50 to 60 characters (bundle SEO-FIX-4; Bing Webmaster Tools, 14 Dec 2026: "title tags too
 * short", aim for about 50 to 60 characters).
 *
 * Why it exists: most public pages had titles of 8 to 30 characters ("SiteName", "Help ·
 * SiteName", "Getting started · SiteName"), which tell a search engine and a reader very little.
 * The rule is the same on the server (the first HTML, server/website-head.ts and friends) and in
 * the browser (each screen's own <title>), so both live here, once:
 * - the page's own title always comes first (Robert, 24 Nov 2026: "page title first, brand last");
 * - then each extra words-part for its kind of page ("Help for writers and readers"), in order,
 *   only while the whole title stays at most 60 characters, so a long title never gets padded;
 * - then the site's name, when it fits in 60 characters, or when the title would otherwise be
 *   shorter than 50 (so a short title always says whose page it is).
 * The extra parts for each kind of page are in src/lib/searchTitleWords.ts (SEO-FIX-5 moved them
 * there, so the chapter reader, which needs only this rule, doesn't download the words).
 * Who calls it: server/website-head.ts, server/app-page-head.ts, server/landing-preview.ts,
 * server/link-preview.ts, the public screens' <title> elements and Staff › Website › Search and
 * sharing (src/features/website/lib/searchPageReport.ts).
 * What it calls: nothing.
 */
/** The lengths a search title aims for (Bing's and Google's advice: about 50 to 60 characters). */
export const searchTitleLength = { shortest: 50, longest: 60 } as const;

/** The separator between a title's parts: the same middle dot the site has always used. */
const SEPARATOR = ' · ';

/**
 * Builds a page's search title: its own title, the extra parts that fit, then the site's name.
 *
 * @param pageTitle - the page's own title ("Getting started"); may be empty
 * @param extras - words that describe the kind of page, most useful first; each is added only
 *   while the whole title stays within 60 characters
 * @param siteName - the site's name from the brand settings ("SiteName"); may be empty
 * @returns the title; the site's name alone when the page has no title of its own
 * Errors: none.
 */
export function fitSearchTitle(
  pageTitle: string,
  extras: readonly string[],
  siteName: string,
): string {
  // Step 1: a page with no title of its own is the site's name alone.
  const main = pageTitle.trim();
  if (main === '') return siteName;
  // Step 2: each extra part joins while the title and the site's name still fit in 60.
  const brandRoom = siteName === '' ? 0 : SEPARATOR.length + siteName.length;
  let title = main;
  for (const extra of extras) {
    const words = extra.trim();
    // A part already in the title, whatever its capitals, is not repeated: the short form of a
    // kind's words ("Gratuit") sits inside its full form ("De citit gratuit").
    if (words === '' || title.toLowerCase().includes(words.toLowerCase())) continue;
    const longer = `${title}${SEPARATOR}${words}`;
    if (longer.length + brandRoom <= searchTitleLength.longest) title = longer;
  }
  // Step 3: the site's name last, when it fits, or when the title is still short without it.
  if (siteName === '') return title;
  const withBrand = `${title}${SEPARATOR}${siteName}`;
  const fits = withBrand.length <= searchTitleLength.longest;
  return fits || title.length < searchTitleLength.shortest ? withBrand : title;
}

/**
 * The first title that fits in 60 characters; when none does, the last (shortest) one, because
 * the work's own name is never cut (SEO doc: "keep the work's title and author and drop the
 * product name first").
 *
 * @param choices - the titles from longest to shortest
 * @returns the title to use
 */
export function firstTitleThatFits(choices: readonly string[]): string {
  const fitting = choices.find((choice) => choice.length <= searchTitleLength.longest);
  return fitting ?? choices.at(-1) ?? '';
}
