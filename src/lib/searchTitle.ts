/**
 * Search titles: the text of a public page's <title>, built so search results get a title of
 * about 50 to 60 characters (bundle SEO-FIX-4; Bing Webmaster Tools, 14 Dec 2026: "title tags too
 * short", aim for about 50 to 60 characters).
 *
 * Why it exists: most public pages had titles of 8 to 30 characters ("ghemotoc", "Help ·
 * ghemotoc", "Getting started · ghemotoc"), which tell a search engine and a reader very little.
 * The rule is the same on the server (the first HTML, server/website-head.ts and friends) and in
 * the browser (each screen's own <title>), so both live here, once:
 * - the page's own title always comes first (Robert, 24 Nov 2026: "page title first, brand last");
 * - then each extra words-part for its kind of page ("Help for writers and readers"), in order,
 *   only while the whole title stays at most 60 characters, so a long title never gets padded;
 * - then the site's name, when it fits in 60 characters, or when the title would otherwise be
 *   shorter than 50 (so a short title always says whose page it is).
 * The extra parts are interface text in src/locales/<language>/seo.json (CLAUDE.md rule 4), read
 * here directly because the server has no i18next. Staff overrides of interface text (S1-E11-18)
 * don't reach them: they are search words, not words on the screen.
 * Who calls it: server/website-head.ts, server/app-page-head.ts, server/landing-preview.ts,
 * server/link-preview.ts, the public screens' <title> elements and Staff › Website › Search and
 * sharing (src/features/website/lib/searchPageReport.ts).
 * What it calls: nothing but the two locale files.
 */
import englishSeo from '../locales/en/seo.json';
import romanianSeo from '../locales/ro/seo.json';

/** The lengths a search title aims for (Bing's and Google's advice: about 50 to 60 characters). */
export const searchTitleLength = { shortest: 50, longest: 60 } as const;

/** The separator between a title's parts: the same middle dot the site has always used. */
const SEPARATOR = ' · ';

/** The kinds of public page that get extra words in their title. */
export type SearchTitleKind = keyof typeof englishSeo.titleExtras;

/**
 * Builds a page's search title: its own title, the extra parts that fit, then the site's name.
 *
 * @param pageTitle - the page's own title ("Getting started"); may be empty
 * @param extras - words that describe the kind of page, most useful first; each is added only
 *   while the whole title stays within 60 characters
 * @param siteName - the site's name from the brand settings ("ghemotoc"); may be empty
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
    if (words === '' || title.includes(words)) continue;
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
 * The extra words for one kind of page, in the page's language (English for any language without
 * its own words yet).
 *
 * @param kind - the kind of page ("help_page", "discover" …)
 * @param language - the page's language code ("ro", "en")
 * @returns the extra parts, most useful first; empty for a kind with none
 */
export function searchTitleExtras(kind: SearchTitleKind, language: string): string[] {
  const words = language === 'ro' ? romanianSeo.titleExtras : englishSeo.titleExtras;
  const extra = words[kind];
  return extra === '' ? [] : [extra];
}
