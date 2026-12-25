/**
 * useRareLanguageNames: makes sure every language on a page has a name (story S1-E5-29; a
 * check of the live search, 25 Dec 2026: the Language filter showed "Aa", "Arp", "Bea" and "Csy").
 *
 * The browser names the common languages itself (Intl.DisplayNames) but not every one a classic
 * is written in, and browsers differ. The full list of English names (world-languages.ts) is long,
 * so it is downloaded only when a page shows a language the browser can't name; from then on
 * languageNameIn() and the functions built on it use it.
 * Who calls it: useLanguagesWrittenIn() (the readers' language filters) and
 * useStoryLanguageNames() (the story page and the reader).
 * What it calls: hasLanguageName(), world-languages.ts and rememberRareLanguageNames().
 */
import { useQuery } from '@tanstack/react-query';

import { hasLanguageName, rememberRareLanguageNames } from './language-names';

/**
 * Downloads the names and hands them to language-names.ts.
 *
 * @returns true once they are in use
 */
async function loadRareLanguageNames(): Promise<true> {
  const { worldLanguageEnglishName } = await import('./world-languages');
  rememberRareLanguageNames(worldLanguageEnglishName);
  return true;
}

/**
 * Draws the calling component again once the names of its rare languages are here.
 *
 * @param languageCodes - the languages the page names; undefined ones (still loading) are skipped
 * @param sentenceLanguage - the interface language
 * @returns true when every language can be named; false while the names load or when that failed
 *   (the code shows instead, and the page works as before)
 */
export function useRareLanguageNames(
  languageCodes: readonly (string | undefined)[],
  sentenceLanguage: string,
): boolean {
  const needsNames = languageCodes.some(
    (code) => code !== undefined && !hasLanguageName(code, sentenceLanguage),
  );
  const names = useQuery({
    queryKey: ['rare-language-names'],
    queryFn: loadRareLanguageNames,
    enabled: needsNames,
    staleTime: Infinity,
    gcTime: Infinity,
  });
  return !needsNames || names.isSuccess;
}
