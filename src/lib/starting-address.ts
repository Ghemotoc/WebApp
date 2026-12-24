/**
 * The address a visit starts at, in the language the app starts in (S1-E18-27).
 *
 * Why: English lives at the plain address and every other language behind its code (LANG-1). A
 * German browser opening "/" starts in German, but the home page reads its words in the address's
 * language, so it asked for the English ones, showed them, and only then moved to "/de". Moving the
 * address before anything is drawn shows the German page at once.
 * The rules are the ones the two layouts keep afterwards, only sooner: a website page follows the
 * language on screen for everyone (LocalisedWebsiteLayout); an app page such as Read does so only
 * for a visitor who never chose a language (AppPageLanguageLayout). Nothing is saved.
 * Search engines: the server's own page and address stay as they were; this runs in the app.
 * Who calls it: src/main.tsx, before the router reads the address.
 * What it calls: websitePlace.ts, appPageLanguages.ts and language-preference.ts.
 */
import { isAppPagePath } from './appPageLanguages';
import { AUTH_SESSION_STORAGE_KEY } from './auth-session-key';
import type { SupportedLanguage } from './i18n';
import { hasDeviceLanguage } from './language-preference';
import {
  isWebsitePagePath,
  olderAddressForward,
  pathAtPlace,
  pathWithoutPlace,
} from './websitePlace';

/**
 * Says whether this browser keeps a sign-in.
 *
 * @returns true when it does; false when it doesn't, or storage is unavailable
 */
function hasKeptSession(): boolean {
  try {
    return window.localStorage.getItem(AUTH_SESSION_STORAGE_KEY) !== null;
  } catch {
    return false;
  }
}

/**
 * The page's own address in the language the app starts in.
 *
 * @param pathname - the address the visit opened on
 * @param language - the language the app starts in
 * @param openLanguages - the open languages the page brought, or null when it brought none
 * @returns the path to start at ("/de" for "/", "/sv/discover" for "/discover"); null when the
 *   address stays as it is
 */
export function startingPathOf(
  pathname: string,
  language: SupportedLanguage,
  openLanguages: readonly string[] | null,
): string | null {
  // Step 1: English stays at the plain address, and a language not known to be open has none yet.
  if (language === 'en' || openLanguages?.includes(language) !== true) return null;
  // Step 2: an address that names a language keeps it, older ones too (they forward by themselves).
  if (olderAddressForward(pathname) !== null || pathWithoutPlace(pathname) !== pathname)
    return null;
  // Step 3: website pages for everyone; app pages only for a visitor who never chose a language.
  const isNewVisitor = !hasDeviceLanguage() && !hasKeptSession();
  const follows = isWebsitePagePath(pathname) || (isNewVisitor && isAppPagePath(pathname));
  return follows ? pathAtPlace({ country: '', language }, pathname) : null;
}
