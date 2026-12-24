/**
 * firstVisitLanguage: the language a first-time visitor sees once the open languages are known
 * (LANG-3; Robert, 17 Dec 2026: "browser language first visit, menu choice remembered", never a
 * language from the visitor's location; replaces the country rule of MARKETS-2a, story S1-E11-31).
 *
 * The rule:
 *   - an address that names its language ("/ro/help", "/sv/help") keeps it: the visitor opened
 *     that page, often from a search result in that language;
 *   - otherwise the browser's first preferred language the site offers (Swedish, Danish or
 *     Norwegian Bokmål only once staff have opened it);
 *   - otherwise English.
 * At a plain address, a choice the visitor made or their account's language always wins: the hook that calls this
 * runs only while neither exists.
 * Who calls it: useFirstVisitLanguage(). What it calls: src/lib/browser-language.ts (the
 * browser rule, shared with the start-up in main.tsx and the server) and src/lib/websitePlace.ts.
 */
import { firstVisitLanguageOf } from '@/lib/browser-language';
import { pathWithoutPlace } from '@/lib/websitePlace';
import type { InterfaceLanguage } from '@/schemas/interfaceLanguages';

/**
 * Picks the first-visit language.
 *
 * @param pathname - the address the visit opened on
 * @param browserLanguages - navigator.languages, most preferred first
 * @param openLanguages - the interface languages staff have opened
 * @returns the language to show, or null when the address names its own language (the page's
 *   layout gives the visitor that one)
 */
export function firstVisitLanguage(
  pathname: string,
  browserLanguages: readonly string[],
  openLanguages: readonly InterfaceLanguage[],
): InterfaceLanguage | null {
  // Step 1: an address with a language in front keeps it.
  if (pathWithoutPlace(pathname) !== pathname) return null;
  // Step 2: the browser's language, when open; English otherwise.
  return firstVisitLanguageOf(browserLanguages, openLanguages);
}
