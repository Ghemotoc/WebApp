/**
 * The interface language this browser last chose (story S1-E1-04).
 *
 * The rule, in order (LANG-3; Robert, 17 Dec 2026: "browser language first visit, menu choice
 * remembered", no language from the visitor's location; replaces the Romanian-first rule of
 * 17 Oct 2026, 11:48, and the country hint of MARKETS-2a):
 *   1. a signed-in person's account language (profiles.locale) wins, on every device;
 *   2. otherwise the language chosen in this browser, kept here;
 *   3. otherwise, on a first visit, the language in the address the visit opened on ("/ro/help");
 *   4. otherwise the browser's own language, when the site offers it (firstVisitLanguageOf);
 *   5. otherwise English.
 * This file is steps 2 to 5 at start-up. Step 1 is src/features/language/hooks/useAccountLanguage.ts;
 * src/features/language/hooks/useFirstVisitLanguage.ts repeats step 4 once the open languages are
 * known, for a language staff opened (Swedish, Danish, Norwegian).
 *
 * Who calls it: src/main.tsx (to start in the right language before the first paint) and the
 * language hooks in src/features/language/hooks/. Nothing here stores the browser's language.
 * Storage: this browser only (localStorage). Storage can be blocked (private windows, strict
 * settings), so every read and write is wrapped and fails quietly to the safe default.
 */
import { defaultLanguage, isSupportedLanguage, type SupportedLanguage } from './i18n';
import { olderAddressForward, pageLanguageOf } from './websitePlace';

/** The localStorage key for the language chosen in this browser. */
export const LANGUAGE_STORAGE_KEY = 'interface-language';

/**
 * Reads the language chosen in this browser.
 *
 * @returns the saved language, or Romanian when nothing valid is saved or storage is unavailable
 */
export function readDeviceLanguage(): SupportedLanguage {
  try {
    const storedValue = window.localStorage.getItem(LANGUAGE_STORAGE_KEY);
    return isSupportedLanguage(storedValue) ? storedValue : defaultLanguage;
  } catch {
    return defaultLanguage;
  }
}

/**
 * Says whether this browser holds a language choice at all (bundle MARKETS-2, part a): the
 * first-visit hint from the country (useFirstVisitLanguage) runs only while it doesn't.
 *
 * @returns true when a valid language is saved; false when none is, or storage is unavailable
 */
export function hasDeviceLanguage(): boolean {
  try {
    return isSupportedLanguage(window.localStorage.getItem(LANGUAGE_STORAGE_KEY));
  } catch {
    return false;
  }
}

/**
 * Keeps the language in this browser, so the next visit opens in it even when signed out.
 *
 * @param language - the language just chosen
 * @returns true when it was saved; false when storage is unavailable (the choice then lasts only
 *   until the page is closed; nothing else breaks)
 */
export function saveDeviceLanguage(language: SupportedLanguage): boolean {
  try {
    window.localStorage.setItem(LANGUAGE_STORAGE_KEY, language);
    return true;
  } catch {
    return false;
  }
}

/** The languages every visitor can read in, before the open languages are read (en and ro). */
const alwaysReadableLanguages: readonly SupportedLanguage[] = ['en', 'ro'];

/** Browser language codes that mean one of our languages under another name. */
const browserLanguageAliases: Record<string, string> = { no: 'nb', nn: 'nb' };

/**
 * The visitor's own language, from the browser's list of preferred languages (LANG-3).
 *
 * @param browserLanguages - navigator.languages, most preferred first ("ro-RO", "en-GB")
 * @param offeredLanguages - the languages the site offers this visitor
 * @returns the first preferred language the site offers; English when none is
 */
export function firstVisitLanguageOf(
  browserLanguages: readonly string[],
  offeredLanguages: readonly SupportedLanguage[],
): SupportedLanguage {
  for (const tag of browserLanguages) {
    // Step 1: "ro-RO" → "ro"; Norwegian "no" and "nn" read as Bokmål.
    const primary = tag.toLowerCase().split('-')[0] ?? '';
    const language = browserLanguageAliases[primary] ?? primary;
    // Step 2: the first one the site offers wins.
    if (isSupportedLanguage(language) && offeredLanguages.includes(language)) return language;
  }
  // Step 3: nothing matched: English, the site's main language.
  return 'en';
}

/**
 * The language the app starts in, before the first paint (steps 2 to 5 of the file header).
 *
 * @param pathname - the address the visit opened on
 * @param browserLanguages - navigator.languages
 * @returns the saved choice; else the address's language when it names one every visitor can
 *   read; else the browser's language among English and Romanian; else English
 */
export function startingLanguageOf(
  pathname: string,
  browserLanguages: readonly string[],
): SupportedLanguage {
  // Step 1: a choice made in this browser.
  if (hasDeviceLanguage()) return readDeviceLanguage();
  // Step 2: an address that names its language ("/ro/discover"); a plain address names none, it
  // is just the English page. An older "/<country>/<language>/…" address is read as the address it
  // forwards to, so "/ro/en" starts in English, not in the "ro" its country happens to spell.
  const pagePath = olderAddressForward(pathname) ?? pathname;
  const addressLanguage = pageLanguageOf(pagePath);
  const namesLanguage =
    pagePath === `/${addressLanguage}` || pagePath.startsWith(`/${addressLanguage}/`);
  if (namesLanguage && isSupportedLanguage(addressLanguage)) {
    if (alwaysReadableLanguages.includes(addressLanguage)) return addressLanguage;
  }
  // Step 3: the browser's own language.
  return firstVisitLanguageOf(browserLanguages, alwaysReadableLanguages);
}
