/**
 * The languages app pages (Discover and its lists, the forums list, the writing prompts,
 * Contact us, the legal pages, the pages of classic writers) can have an address in (LANG-2;
 * Robert, 17 Dec 2026: English is the default, other languages sit on top). English lives at the
 * plain address ("/discover"), every other language behind its code
 * ("/ro/discover"). Since S1-E18-02 that is every interface language, so opening one needs no
 * release: staff open it, and the pages behind its code start to count. Which languages are open is
 * asked where it matters: server/open-languages.ts for the first HTML and search engines,
 * useOpenInterfaceLanguages() for the menu. A closed language's address leads to the plain one.
 *
 * Who calls it: server/app-page-language.ts (the first HTML's words, canonical and hreflang
 * links), src/app/router.tsx (the routes behind a language code) and AppPageLanguageLayout (the
 * interface takes the address's language on a first visit).
 * What it calls: the one list of interface languages.
 */
import {
  interfaceLanguages,
  isInterfaceLanguage,
  type InterfaceLanguage,
} from '../schemas/interfaceLanguages';

/** The languages app pages can have an address in, the plain-address one (English) first. */
export const appPageLanguages = interfaceLanguages;

/** One of those languages. */
export type AppPageLanguage = InterfaceLanguage;

/** The languages whose app pages sit under a prefix ("ro" → "/ro/discover"). */
export const prefixedAppPageLanguages = appPageLanguages.filter((language) => language !== 'en');

/**
 * Says whether a language can have app pages at an address of its own, open or not.
 *
 * @param language - a language code such as "ro" or "sv"
 * @returns true for every interface language
 */
export function isAppPageLanguage(language: string): language is AppPageLanguage {
  return isInterfaceLanguage(language);
}

/**
 * The app pages that exist in every app page language: Discover, a named list a visitor may open
 * ("/discover/all/classics", S1-E5-35), a category, genre, mood (MOODS-3)
 * or tag list ("/discover/g/romance"), the forums list, the writing prompts (S1-E18-54), Contact us,
 * the legal pages (S1-E14-10) and the pages of classic writers (S1-E5-17).
 */
const appPagePathPattern =
  /^\/(?:discover(?:\/[cgmt]\/[^/]+|\/all\/(?:popular|rising|shared|updated|new|completed|classics|cookbooks))?|forums|contact|authors\/[^/]+|character-(?:last-)?names(?:\/[^/]+){0,3}|prompts(?:\/[^/]+){0,2}|legal\/[^/]+)\/?$/;

/**
 * Says whether a plain (English) path is an app page with a copy in every open language.
 *
 * @param path - a path without a language in front, such as "/discover/g/romance"
 * @returns true for Discover, its named, category, genre, mood and tag lists, the forums list, the
 *   writing prompts, Contact us, a legal page and a classic writer's page
 */
export function isAppPagePath(path: string): boolean {
  return appPagePathPattern.test(path);
}
