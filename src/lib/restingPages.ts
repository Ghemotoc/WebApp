/**
 * The landing pages that are off the site for now (S1-E20-19).
 *
 * A resting page keeps its words in the CMS, but nothing leads to it: it has no link in the footer,
 * it is not in the sitemap or in llms.txt, and its address leads to the home page. To bring a page
 * back, take its name out of the list below and put its link back in src/app/navigation.ts.
 *
 * Who calls it: LandingPageScreen in the app, and on the server landing-preview.ts (the forward),
 * sitemap.ts and llms-txt.ts. What it calls: src/lib/websitePlace.ts for the language in an address.
 */
import { fallbackPlace, pageLanguageOf, pagePathOf, pathAtPlace } from './websitePlace';

/** The names of the resting pages: the last part of "/c/<name>". */
const restingLandingPages: readonly string[] = [
  // The page about the apps rests until the apps can be downloaded (Robert, 31 Dec 2026).
  'apps',
];

/**
 * Says whether a landing page is off the site for now.
 *
 * @param slug - the page's name, for example "apps"
 * @returns true for a resting page
 */
export function isRestingLandingPage(slug: string): boolean {
  return restingLandingPages.includes(slug);
}

/**
 * Says whether an address belongs to a resting page, in any language.
 *
 * @param pathname - for example "/c/apps", "/ro/c/apps" or the older "/se/sv/c/apps"
 * @returns true when the page at this address is off the site for now
 */
export function isRestingPagePath(pathname: string): boolean {
  const [, folder, slug, ...rest] = pagePathOf(pathname.replace(/\/+$/, '')).split('/');
  return folder === 'c' && rest.length === 0 && isRestingLandingPage(slug ?? '');
}

/**
 * The home page in the language of an address, where a resting page's visitors go.
 *
 * @param pathname - the address the visitor opened, for example "/ro/c/apps"
 * @returns "/ro", or "/" for a plain address
 */
export function homePathFor(pathname: string): string {
  return pathAtPlace({ ...fallbackPlace, language: pageLanguageOf(pathname) }, '/');
}
