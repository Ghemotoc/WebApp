/**
 * useFirstVisitLanguage: on a first visit, makes sure the site is in the browser's own language
 * once the open languages are known (LANG-3, replacing the country rule of MARKETS-2a; the rule is
 * in ../lib/firstVisitLanguage.ts). main.tsx already started in that language by the same rule
 * (S1-E18-27), so most visits change nothing here. Only when the page came without the list of open
 * languages did the app trust the browser; a language staff have closed then gives way to the
 * next one the browser prefers, or English.
 *
 * It runs once per page load and only while this browser holds no language choice: a language the
 * visitor picked, or their account's language (useAccountLanguage saves it to this browser), always
 * wins. It doesn't save its own answer, so when staff later open Swedish, a Swedish visitor who
 * never picked a language gets Swedish on their next visit.
 * Who calls it: AppLayout, once for the whole app. What it calls: the languages table for the open
 * languages, then i18next to switch the screen. The browser's language is read, never stored.
 */
import { useContext, useEffect } from 'react';
import { I18nContext } from 'react-i18next';

import { hasDeviceLanguage } from '@/lib/language-preference';
import type { InterfaceLanguage } from '@/schemas/interfaceLanguages';

import { languageChoiceCount } from '../api/profileLocale';
import { firstVisitLanguage } from '../lib/firstVisitLanguage';
import { settleVisitLanguage } from '../lib/settleVisitLanguage';
import { fetchOpenInterfaceLanguages } from './useOpenInterfaceLanguages';

/**
 * Reads the open interface languages once, for the hint.
 *
 * @returns the open languages; null when the read fails (the page then stays as it is)
 */
async function readOpenLanguages(): Promise<readonly InterfaceLanguage[] | null> {
  try {
    return await fetchOpenInterfaceLanguages();
  } catch {
    return null;
  }
}

/** Shows a first-time visitor the browser's own language, when the site offers it. */
export function useFirstVisitLanguage(): void {
  // The one translation instance, as in useAccountLanguage (a stable object across changes).
  const { i18n } = useContext(I18nContext);
  useEffect(() => {
    let isMounted = true;
    // Step 0: on every visit, a language the address named that turns out to be closed gives way
    // to the visitor's own (S1-E18-25).
    const visitLanguage = settleVisitLanguage(i18n);
    // Step 1: a browser that already holds a choice keeps it; nothing to ask.
    if (hasDeviceLanguage()) return undefined;
    const choicesBefore = languageChoiceCount();
    async function applyHint() {
      // Step 2: an open language the address named stays; otherwise, the open languages.
      if ((await visitLanguage) !== null) return;
      const openLanguages = await readOpenLanguages();
      if (openLanguages === null) return;
      // Step 3: the visitor (or their account) may have chosen while we asked; that choice wins.
      if (!isMounted || hasDeviceLanguage() || languageChoiceCount() !== choicesBefore) return;
      const hinted = firstVisitLanguage(
        window.location.pathname,
        navigator.languages,
        openLanguages,
      );
      // Step 4: usually the page is in that language already. If its text could not load when the
      // app started, this asks for it once more.
      if (hinted !== null && i18n.language !== hinted) await i18n.changeLanguage(hinted);
    }
    // A failed hint is not worth telling anyone about: the page simply stays in the default.
    void applyHint().catch(() => undefined);
    return () => {
      isMounted = false;
    };
  }, [i18n]);
}
