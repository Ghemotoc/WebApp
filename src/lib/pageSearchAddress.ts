/**
 * The one form of a page's address that staff's search words are saved under (bundle SEO-META-1;
 * Robert, 15 Dec 2026: an editable Meta Title and Meta Description for every page).
 *
 * Why it exists: the same page reaches the server and the app in several spellings
 * ("/discover/", "/ro/ro/help", "/discover/t/Fantezie", "/discover/t/%C8%99tiin%C8%9B%C4%83"), and the
 * row in page_search_overrides must be found from every one of them. Both sides call this, so they
 * always agree; the database refuses any other form (page_search_address_problem()).
 * Who calls it: server/page-search-override.ts (the first HTML), src/lib/usePageSearchOverride.ts
 * (the app's <title>) and the staff editor (src/features/website).
 * What it calls: the list of address languages in src/lib/websitePlace.ts.
 */

import { prefixedAddressLanguages } from './websitePlace';

/**
 * A language in front of a website address ("/ro/help", LANG-1), or an older country and
 * language ("/ro/ro/help", LOCALISE-1): both name the same page as its plain English address.
 */
const PLACE_PREFIX = new RegExp(
  `^\\/(?:[a-z]{2}\\/[a-z]{2,3}(?=\\/)|(?:${prefixedAddressLanguages.join('|')})(?=\\/|$))`,
);

/**
 * Turns any spelling of an address into the saved form: decoded, lower case, without the language
 * (or an older country and language) in front, without a trailing slash, query or fragment.
 *
 * @param pathname - the address's path, for example "/RO/ro/help/" or "/discover/t/F%C4%83"
 * @returns the saved form, for example "/help" or "/discover/t/fă"; "/" for the home page
 * Errors: none; a path that can't be decoded is used as it was written.
 */
export function pageSearchAddressOf(pathname: string): string {
  // Step 1: only the path, never a query or fragment.
  const path = pathname.split(/[?#]/)[0] ?? '';
  // Step 2: decoded, so "%C8%99" and "ș" are the same address.
  let decoded = path;
  try {
    decoded = decodeURIComponent(path);
  } catch {
    // A broken escape: keep the path as written; it simply won't match a saved row.
  }
  // Step 3: lower case, without the language in front and without trailing slashes.
  const lowered = decoded.toLowerCase().replace(PLACE_PREFIX, '');
  const trimmed = lowered.replace(/\/+$/, '');
  return trimmed === '' ? '/' : trimmed;
}

/**
 * Puts the site's name into staff's words: "{{productName}}" lets them name the site without
 * typing it, so a rename needs no edit (CLAUDE.md: names and domains are settings).
 *
 * @param text - the saved title or description
 * @param siteName - the site's name from the brand settings
 * @returns the text with every placeholder filled in
 */
export function withSiteNameIn(text: string, siteName: string): string {
  return text.replaceAll('{{productName}}', siteName);
}

/** The fixed pages that take staff's search words (the same list as page_search_address_problem()). */
const FIXED_PAGES: ReadonlySet<string> = new Set([
  '/discover',
  '/forums',
  '/contact',
  '/help',
  '/sign-up',
  '/sign-in',
]);

/**
 * Says whether staff may write search words for an address: the fixed pages above, every genre,
 * tag and category page and every legal page. The home page, help pages, guides and landing pages
 * have a Search and sharing box in their own editors instead. The database checks the same rule
 * (page_search_address_problem(), migration …_seo_meta_1_page_search_overrides.sql).
 *
 * @param address - an address in its saved form (pageSearchAddressOf)
 * @returns true when the address takes words
 */
export function takesPageSearchWords(address: string): boolean {
  if (FIXED_PAGES.has(address)) return true;
  if (/^\/discover\/(c|t|g)\/[^/]+$/.test(address)) return true;
  return /^\/legal\/[a-z0-9-]+$/.test(address);
}
