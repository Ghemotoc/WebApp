/**
 * The languages app pages (Discover and its lists, the forums list, Contact us, the legal pages) are
 * written in (LANG-2; Robert, 17 Dec 2026: English is the default, other languages sit on top). English
 * lives at the plain address ("/discover"), Romanian under "/ro" ("/ro/discover"). Only languages
 * whose interface words exist in full in the locale files have app pages of their own.
 *
 * Who calls it: server/app-page-language.ts (the first HTML's words, canonical and hreflang
 * links), src/app/router.tsx (the "/ro" routes) and AppPageLanguageLayout (the interface takes
 * the address's language on a first visit).
 * What it calls: nothing.
 */

/** The languages app pages are written in, the plain-address one (English) first. */
export const appPageLanguages = ['en', 'ro'] as const;

/** One of those languages. */
export type AppPageLanguage = (typeof appPageLanguages)[number];

/** The languages whose app pages sit under a prefix ("ro" → "/ro/discover"). */
export const prefixedAppPageLanguages = appPageLanguages.filter((language) => language !== 'en');

/**
 * Says whether a language has app pages of its own.
 *
 * @param language - a language code such as "ro" or "sv"
 * @returns true for English and Romanian
 */
export function isAppPageLanguage(language: string): language is AppPageLanguage {
  return (appPageLanguages as readonly string[]).includes(language);
}

/**
 * The app pages that exist in every app page language: Discover, a category, genre, mood (MOODS-3)
 * or tag list ("/discover/g/romance"), the forums list, Contact us and the legal pages (S1-E14-10).
 */
const appPagePathPattern = /^\/(?:discover(?:\/[cgmt]\/[^/]+)?|forums|contact|legal\/[^/]+)\/?$/;

/**
 * Says whether a plain (English) path is an app page with a copy in every app page language.
 *
 * @param path - a path without a language in front, such as "/discover/g/romance"
 * @returns true for Discover, its category, genre, mood and tag lists, the forums list, Contact us
 *   and a legal page
 */
export function isAppPagePath(path: string): boolean {
  return appPagePathPattern.test(path);
}
