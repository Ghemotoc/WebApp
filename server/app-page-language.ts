/**
 * The language of an app page's address (LANG-2; Robert, 17 Dec 2026: English is the default,
 * other languages sit on top): "/discover/g/romance" is the English page, "/ro/discover/g/romance"
 * the Romanian one. Only languages whose words exist in the locale files (English and Romanian
 * today) have app pages of their own.
 *
 * Who calls it: server/list-page-head.ts and server/app-page-head.ts, for the address, the words'
 * language, the canonical link and the hreflang links.
 * What it calls: src/lib/websitePlace.ts, the one place addresses get their language, and
 * src/lib/appPageLanguages.ts, the list of languages app pages exist in.
 */
import { pageLanguageOf, pathAtPlace, pathWithoutPlace } from '../src/lib/websitePlace.ts';
import {
  appPageLanguages,
  isAppPageLanguage,
  type AppPageLanguage,
} from '../src/lib/appPageLanguages.ts';
import type { PageAlternate } from './website-head.ts';

export { appPageLanguages, type AppPageLanguage };

/**
 * Splits an app page's address into its language and its own path.
 *
 * @param pathname - for example "/ro/discover" or "/discover"
 * @returns the language ("ro"; "en" for a plain address) and the path without it ("/discover"),
 *   or null for a language with no app pages of its own ("/sv/discover")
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

/**
 * The hreflang links of an app page: one per language, then x-default, the English page.
 *
 * @param origin - the site's origin
 * @param path - the page's own path ("/discover/g/romance")
 * @returns the alternates, for websiteHeadTags()
 */
export function appPageAlternates(origin: string, path: string): PageAlternate[] {
  const alternates: PageAlternate[] = appPageLanguages.map((language) => ({
    hreflang: language,
    url: `${origin}${appPagePathIn(language, path)}`,
  }));
  alternates.push({ hreflang: 'x-default', url: `${origin}${appPagePathIn('en', path)}` });
  return alternates;
}
