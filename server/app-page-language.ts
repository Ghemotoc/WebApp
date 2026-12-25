/**
 * The language of an app page's address (LANG-2; Robert, 17 Dec 2026: English is the default,
 * other languages sit on top): "/discover/g/romance" is the English page, "/ro/discover/g/romance"
 * the Romanian one. Every language staff open has app pages of its own (S1-E18-02); an address in
 * a closed one leads to the plain page.
 *
 * Who calls it: server/list-page-head.ts, app-page-head.ts and legal-head.ts, for the address, the
 * words' language, the canonical link and the hreflang links.
 * What it calls: src/lib/websitePlace.ts, the one place addresses get their language, and
 * src/lib/appPageLanguages.ts, the list of languages app pages can exist in. Which of them are open
 * comes from the handler's host (server/open-languages.ts).
 */
import { pageLanguageOf, pathAtPlace, pathWithoutPlace } from '../src/lib/websitePlace.ts';
import {
  appPageLanguages,
  isAppPageLanguage,
  type AppPageLanguage,
} from '../src/lib/appPageLanguages.ts';
import type { PageAlternate } from './website-head.ts';

export { appPageLanguages, isAppPageLanguage, type AppPageLanguage };

/**
 * Splits an app page's address into its language and its own path.
 *
 * @param pathname - for example "/ro/discover" or "/discover"
 * @returns the language ("ro"; "en" for a plain address) and the path without it ("/discover"),
 *   or null for a language that isn't an interface language
 */
export function appPageAddressOf(
  pathname: string,
): { language: AppPageLanguage; path: string } | null {
  const language = pageLanguageOf(pathname);
  if (!isAppPageLanguage(language)) return null;
  return { language, path: pathWithoutPlace(pathname) };
}

/**
 * An app page's address in one language.
 *
 * @param language - the page's language
 * @param path - the page's own path ("/discover")
 * @returns "/discover" for English, "/ro/discover" for Romanian
 */
export function appPagePathIn(language: string, path: string): string {
  return pathAtPlace({ country: '', language }, path);
}

/** What every app page handler may ask its host about languages (S1-E18-02). */
export interface OpenLanguagesHost {
  /** The languages that have pages; a host without it (the unit tests) has English and Romanian. */
  findOpenLanguages?: () => Promise<readonly AppPageLanguage[]>;
}

/**
 * The languages that have pages, as the host knows them.
 *
 * @param host - the handler's host
 * @returns the open languages, English first
 */
export async function openLanguagesFrom(
  host: OpenLanguagesHost,
): Promise<readonly AppPageLanguage[]> {
  return host.findOpenLanguages === undefined ? ['en', 'ro'] : host.findOpenLanguages();
}

/**
 * The way from an address in a closed language to the same page at its plain address. For now, not
 * for good (302): browsers keep a 301, and the language opens one day.
 *
 * @param url - the request's address ("/sv/discover?sort=new")
 * @param openLanguages - the languages that have pages
 * @returns the forward, or null when the address's language is open
 */
export function closedLanguageForward(
  url: URL,
  openLanguages: readonly AppPageLanguage[],
): Response | null {
  const address = appPageAddressOf(url.pathname);
  if (address === null || openLanguages.includes(address.language)) return null;
  return new Response(null, {
    status: 302,
    headers: { Location: `${address.path}${url.search}` },
  });
}

/**
 * The hreflang links of an app page: one per open language, then x-default, the English page.
 *
 * @param origin - the site's origin
 * @param path - the page's own path ("/discover/g/romance")
 * @param languages - the languages the page can be read in, English first
 * @returns the alternates, for websiteHeadTags()
 */
export function appPageAlternates(
  origin: string,
  path: string,
  languages: readonly AppPageLanguage[],
): PageAlternate[] {
  const alternates: PageAlternate[] = languages.map((language) => ({
    hreflang: language,
    url: `${origin}${appPagePathIn(language, path)}`,
  }));
  alternates.push({ hreflang: 'x-default', url: `${origin}${appPagePathIn('en', path)}` });
  return alternates;
}
