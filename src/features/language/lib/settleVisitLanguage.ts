/**
 * settleVisitLanguage: makes sure the language a visit opened in is one staff have opened
 * (S1-E18-25).
 *
 * Why: the app starts in the address's language ("/sv") before the first paint. The page usually
 * brings the list of open languages with it, but not always (src/lib/startData.ts). Without the
 * list the app trusts the address, and this asks the database a moment later.
 * Who calls it: useFirstVisitLanguage() on every visit, and useAccountLanguage() before it shows
 * the account's language. What it calls: fetchOpenInterfaceLanguages(), then i18next when the
 * language turns out to be closed.
 */
import type { i18n as I18nInstance } from 'i18next';

import type { SupportedLanguage } from '@/lib/i18n';
import { startingLanguageOf } from '@/lib/language-preference';
import { currentVisitLanguage, endVisitLanguage } from '@/lib/visit-language';

import {
  alwaysOpenLanguages,
  fetchOpenInterfaceLanguages,
} from '../hooks/useOpenInterfaceLanguages';

/** The check under way for one instance, so both callers wait for the same one. */
const checks = new WeakMap<I18nInstance, Promise<void>>();

/**
 * Ends the visit's language when staff have not opened it, and shows the visitor's own instead.
 *
 * @param i18n - the translation instance on screen
 * @param language - the language the visit opened in
 * Errors: none; when the list can't be read, the page stays in the language of its address.
 */
async function endWhenClosed(i18n: I18nInstance, language: SupportedLanguage): Promise<void> {
  try {
    // Step 1: an open language stays. So does everything once the person has picked a language.
    const openLanguages = await fetchOpenInterfaceLanguages();
    if (openLanguages.includes(language) || currentVisitLanguage() !== language) return;
    // Step 2: a closed one gives way to the choice kept in this browser, or the browser's own
    // language: what a plain address would have started in.
    endVisitLanguage();
    await i18n.changeLanguage(startingLanguageOf('/', navigator.languages, openLanguages));
  } catch (error) {
    console.warn(error instanceof Error ? error.message : 'Could not check the page language.');
  }
}

/**
 * The visit's language, once it is certain that it counts.
 *
 * @param i18n - the translation instance on screen
 * @returns the language, or null when the person's own language counts
 * Errors: none.
 */
export async function settleVisitLanguage(i18n: I18nInstance): Promise<SupportedLanguage | null> {
  const language = currentVisitLanguage();
  if (language !== null && !alwaysOpenLanguages.includes(language)) {
    const check = checks.get(i18n) ?? endWhenClosed(i18n, language);
    checks.set(i18n, check);
    await check;
  }
  return currentVisitLanguage();
}
