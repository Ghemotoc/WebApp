/**
 * websitePlace: the language at the start of a website page's address (bundle LANG-1; Robert,
 * 17 Dec 2026: "English should be the default! and other languages are on top", and the
 * language rule of the genres and tags doc, proposal 8, agreed the same day).
 *
 * The rule: English lives at the plain address ("/help", "/c/about", "/" for the home page);
 * every other language puts its code in front ("/ro/help", "/sv/c/about", "/ro" for the home
 * page). No address carries a country: one page is translated into each language, and the few
 * words that differ by country ("country wording", LOCALISE-1) come from the visitor's
 * connection, never from the address. This replaces LOCALISE-1's "/<country>/<language>/…"
 * (Robert, 11 Nov 2026); those older addresses forward here for good (olderAddressForward()).
 *
 * Who calls it: the website routes and links (src/features/website/), the gates that keep some
 * pages open, and the server's head tags, sitemap and llms.txt (server/website-head.ts,
 * server/landing-preview.ts, server/guide-head.ts, server/llms-txt.ts). It is plain text handling
 * with one import of plain data, so both sides share it.
 */
import { interfaceLanguages } from '../schemas/interfaceLanguages';

/**
 * Whose words a website page is read in: its language, and the country whose own wording (if
 * staff wrote any) replaces the shared page's. The address only ever carries the language.
 */
export interface WebsitePlace {
  /**
   * Lower-case country code ("se") whose wording to prefer, or "" for the shared page that every
   * country reads. Addresses never say it, so the server always reads the shared page.
   */
  country: string;
  /** Lower-case language code, such as "sv"; "en" for the plain address. */
  language: string;
}

/**
 * A market as the places list needs it (the database's website_places()): its country code
 * ("SE"), the languages its pages can be read in, and the ones search engines are told about
 * (the open languages of an open market; none while either is closed).
 */
export interface WebsiteMarket {
  countryCode: string;
  languages: string[];
  listedLanguages: string[];
}

/** The language of the plain address (Robert, 17 Dec 2026: English is the default). */
export const plainAddressLanguage = 'en';

/**
 * The languages that put their code in front of an address: every interface language except
 * English. Kept to this fixed list, so an app address can never be mistaken for a language
 * ("/api", "/me" and the like are not on it).
 */
export const prefixedAddressLanguages: readonly string[] = interfaceLanguages.filter(
  (language) => language !== plainAddressLanguage,
);

/** The place of the plain address: English, the shared page. */
export const fallbackPlace: WebsitePlace = { country: '', language: plainAddressLanguage };

/**
 * Reads the language code a path starts with, when it starts with one of the prefixed languages.
 *
 * @param pathname - for example "/sv/help" or "/discover"
 * @returns "sv", or null when the path has no language in front
 */
function prefixOf(pathname: string): string | null {
  // The first part of the path, between the first and second slash.
  const firstPart = pathname.split('/')[1] ?? '';
  return prefixedAddressLanguages.includes(firstPart) ? firstPart : null;
}

/**
 * Reads the language from the start of a path.
 *
 * @param pathname - for example "/sv/help"
 * @returns the place (shared wording) when the path starts with a language; null for a plain
 *   address, which is English (see pageLanguageOf())
 */
export function placeOfPath(pathname: string): WebsitePlace | null {
  const language = prefixOf(pathname);
  return language === null ? null : { country: '', language };
}

/**
 * Says which language a website page's address is in.
 *
 * @param pathname - for example "/ro/help" or "/help"
 * @returns the language in front, or English for a plain address
 */
export function pageLanguageOf(pathname: string): string {
  return prefixOf(pathname) ?? plainAddressLanguage;
}

/**
 * Takes the language off the start of a path.
 *
 * @param pathname - for example "/sv/help" or "/discover"
 * @returns the page's own path ("/help"; "/" for the home page); unchanged when there is no
 *   language in front
 */
export function pathWithoutPlace(pathname: string): string {
  const language = prefixOf(pathname);
  if (language === null) return pathname;
  const rest = pathname.slice(language.length + 1);
  return rest === '' ? '/' : rest;
}

/**
 * Puts a language at the start of a page's path.
 *
 * @param place - the place; only its language counts
 * @param path - the page's own path, starting with "/" ("/help", "/"); may end in "?…" or "#…"
 * @returns "/sv/help" ("/sv" for the home page); the plain path for English
 */
export function pathAtPlace(place: WebsitePlace, path: string): string {
  if (place.language === plainAddressLanguage) return path;
  const prefix = `/${place.language}`;
  return path === '/' ? prefix : `${prefix}${path.replace(/^\/(?=[?#])/, '')}`;
}

/**
 * The pages that have a language in their address: the home page, the help centre and pages,
 * landing pages and the writing guides (GUIDES-2).
 */
const websitePagePattern = /^\/($|[?#]|help(\/|$|[?#])|guides(\/|$|[?#])|c\/)/;

/**
 * Says whether a path is one of the website's pages (the ones with a language in the address).
 *
 * @param path - a path without a language, such as "/help/reporting" or "/discover"
 * @returns true for "/", "/help", "/help/<name>", "/guides" and below it, and "/c/<name>"
 */
export function isWebsitePagePath(path: string): boolean {
  return websitePagePattern.test(path);
}

/**
 * Says whether a language can be read on the website: English always, any other language once a
 * market offers it.
 *
 * @param markets - the markets list
 * @param place - the place from an address
 * @returns true when some market offers the language (or it is English)
 */
export function isKnownPlace(markets: WebsiteMarket[], place: WebsitePlace): boolean {
  if (place.language === plainAddressLanguage) return true;
  return markets.some((market) => market.languages.includes(place.language));
}

/**
 * The languages search engines are told about: every language an open market lists, each once,
 * English first.
 *
 * @param markets - the markets list
 * @returns for example ["en", "ro"]; empty while no market is open
 */
export function listedLanguagesOf(markets: WebsiteMarket[]): string[] {
  const listed = new Set<string>();
  for (const market of markets) {
    for (const language of market.listedLanguages) listed.add(language);
  }
  const ordered = [...listed].sort();
  return ordered.includes(plainAddressLanguage)
    ? [plainAddressLanguage, ...ordered.filter((language) => language !== plainAddressLanguage)]
    : ordered;
}

/** An older LOCALISE-1 address: "/<country>/<language>", then the page or nothing. */
const olderAddressPattern = /^\/([a-z]{2})\/([a-z]{2,3})(?=\/|$)/;

/**
 * Says where an older "/<country>/<language>/…" address (LOCALISE-1, 11 Nov 2026) now lives.
 *
 * @param pathname - for example "/se/sv/help" or "/ro/en/c/about"
 * @returns the new path ("/sv/help", "/c/about"), or null when the path isn't an older address.
 *   The language must be an interface language, so a new address such as "/ro/help" is never
 *   read as an older one.
 */
export function olderAddressForward(pathname: string): string | null {
  const match = olderAddressPattern.exec(pathname);
  if (match === null) return null;
  const language = match[2] ?? '';
  if (!(interfaceLanguages as readonly string[]).includes(language)) return null;
  const rest = pathname.slice(match[0].length);
  return pathAtPlace({ country: '', language }, rest === '' ? '/' : rest);
}

/**
 * Says where an address that spells out English ("/en/guides") lives: at the plain address, because
 * English needs no language in front (S1-E11-62).
 *
 * @param pathname - for example "/en/guides/start" or "/en"
 * @returns the plain path ("/guides/start", "/"), or null when the path doesn't start with "/en"
 */
export function englishAddressForward(pathname: string): string | null {
  const match = /^\/en(?=\/|$)\/*(.*)$/.exec(pathname);
  // The slashes after "/en" become one: "//name" would send the browser to another site.
  return match === null ? null : `/${match[1] ?? ''}`;
}

/**
 * The page's own path, whatever language (or older country and language) is in front of it.
 *
 * @param pathname - for example "/ro/help", "/se/sv/help" (older) or "/discover"
 * @returns "/help", "/help" or "/discover": what a gate reads to know which page this is, so an
 *   older address is treated as its page before it forwards
 */
export function pagePathOf(pathname: string): string {
  return pathWithoutPlace(olderAddressForward(pathname) ?? pathname);
}
