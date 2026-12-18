/**
 * Gives app pages (Discover and its lists, the forums list, Contact us) the language of their
 * address on a first visit (LANG-2; Robert, 17 Dec 2026: English at the plain address, Romanian
 * under "/ro"). A signed-out visitor who hasn't picked a language yet, arriving at "/discover",
 * sees the page in English; arriving at "/ro/discover", in Romanian. That way the page a search
 * engine renders says the same as the first HTML the server sent (server/app-page-head.ts and
 * server/list-page-head.ts).
 * This happens only on the page the visit starts on (opened from a search result or a link): a
 * visitor who reached Discover through the site's own links keeps the language they were reading
 * in. A member, or a visitor who picked a language from the menu, keeps their own language
 * wherever they land: the address never moves them, so in-app links to "/discover" keep working
 * for a Romanian reader.
 *
 * Who calls it: src/app/router.tsx, as a layout route around the app pages and their "/ro" copies.
 * What it calls: useSession, useOpenInterfaceLanguagesState, hasDeviceLanguage and i18next.
 */
import { useEffect, useRef } from 'react';
import { useTranslation } from 'react-i18next';
import { Outlet, useLocation } from 'react-router';

import { useSession } from '@/features/auth/hooks/useSession';
import { useOpenInterfaceLanguagesState } from '@/features/language/hooks/useOpenInterfaceLanguages';
import { isAppPageLanguage } from '@/lib/appPageLanguages';
import { hasDeviceLanguage } from '@/lib/language-preference';
import { pageLanguageOf } from '@/lib/websitePlace';

/**
 * Switches the interface to the address's language once, on arrival, for a visitor with no
 * language of their own.
 *
 * @param language - the address's language ("en" or "ro")
 * @param isFirstPage - true when this is the page the visit started on
 */
function useAddressLanguageOnArrival(language: string, isFirstPage: boolean): void {
  const { i18n } = useTranslation();
  const { userId, isKnown: isSessionKnown } = useSession();
  const { languages: openLanguages, isKnown: areLanguagesKnown } = useOpenInterfaceLanguagesState();
  // The language last arrived at: the switch happens once per arrival, never again after the
  // visitor picks another language from the menu while on the page.
  const arrivedIn = useRef<string | null>(null);
  useEffect(() => {
    // Step 1: wait until we know who is visiting and which languages the menu offers.
    if (!isSessionKnown || !areLanguagesKnown) return;
    // Step 2: only a new arrival on the page the visit started on counts.
    if (!isFirstPage || arrivedIn.current === language) return;
    arrivedIn.current = language;
    // Step 3: only a signed-out visitor with no language chosen, and only to a language the
    // menu offers and app pages exist in.
    const hasNoChoice = userId === null && !hasDeviceLanguage();
    if (!hasNoChoice || !isAppPageLanguage(language) || !openLanguages.includes(language)) return;
    if (i18n.resolvedLanguage === language) return;
    void i18n.changeLanguage(language);
  }, [language, isFirstPage, isSessionKnown, areLanguagesKnown, userId, openLanguages, i18n]);
}

/**
 * The layout: sets the language on arrival, then shows the page itself.
 *
 * @returns the child route
 */
export function AppPageLanguageLayout() {
  const { pathname, key } = useLocation();
  // React Router gives the location the visit opened on the key "default"; every in-app
  // navigation gets a new one.
  useAddressLanguageOnArrival(pageLanguageOf(pathname), key === 'default');
  return <Outlet />;
}
