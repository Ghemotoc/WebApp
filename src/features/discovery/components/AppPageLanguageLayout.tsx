/**
 * Gives app pages (Discover and its lists, the forums list, Contact us) the language of their
 * address on a first visit (LANG-2; Robert, 17 Dec 2026: English at the plain address, Romanian
 * under "/ro"). A signed-out visitor who hasn't picked a language yet, arriving at "/discover",
 * sees the page in English; arriving at "/ro/discover", in Romanian. That way the page a search
 * engine renders says the same as the first HTML the server sent (server/app-page-head.ts and
 * server/list-page-head.ts).
 * At a plain address a visitor whose browser reads Romanian moves to the Romanian page (LANG-3),
 * and one whose browser reads another open language to that one's (S1-E18-02).
 * This happens only on the page the visit starts on (opened from a search result or a link): a
 * visitor who reached Discover through the site's own links keeps the language they were reading
 * in. A member, or a visitor who picked a language from the menu, reads an address that names an
 * open language in it too, because the app starts in it (S1-E18-25; src/lib/visit-language.ts). At
 * a plain address they keep their own language, and the address never moves them, so in-app links to "/discover" keep working
 * for a Romanian reader.
 *
 * Who calls it: src/app/router.tsx, as a layout route around the app pages and their "/ro" copies.
 * What it calls: useSession, useOpenInterfaceLanguagesState, hasDeviceLanguage, lib/arrivalStep.ts
 * (the decision) and i18next.
 */
import { useEffect, useRef } from 'react';
import { useTranslation } from 'react-i18next';
import { Outlet, useLocation, useNavigate } from 'react-router';

import { useSession } from '@/features/auth/hooks/useSession';
import { useOpenInterfaceLanguagesState } from '@/features/language/hooks/useOpenInterfaceLanguages';
import { hasDeviceLanguage } from '@/lib/language-preference';
import { pageLanguageOf } from '@/lib/websitePlace';

import { arrivalStep } from '../lib/arrivalStep';

/**
 * On the page the visit started on, keeps a visitor with no language of their own and the
 * address in the same language: an address that names its language ("/ro/discover") gives the
 * interface that language; at a plain address the browser's language, which chose the interface
 * when the app started (LANG-3), moves the address ("/discover" → "/ro/discover").
 *
 * @param pathname - the address
 * @param isFirstPage - true when this is the page the visit started on
 */
function useAddressLanguageOnArrival(pathname: string, isFirstPage: boolean): void {
  const { i18n } = useTranslation();
  const navigate = useNavigate();
  const { search, hash } = useLocation();
  const { userId, isKnown: isSessionKnown } = useSession();
  const { languages: openLanguages, isKnown: areLanguagesKnown } = useOpenInterfaceLanguagesState();
  const interfaceLanguage = i18n.resolvedLanguage ?? '';
  // The address and interface language last looked at: the step happens once for each pair. The
  // app starts in English or Romanian, and a browser's Danish follows a moment later
  // (useFirstVisitLanguage), so the address must be looked at again then. A language picked from
  // the menu never comes here: the menu saves the choice first, and step 3 below stops at it.
  const arrivedAt = useRef<string | null>(null);
  useEffect(() => {
    // Step 1: wait until we know who is visiting and which languages the menu offers.
    if (!isSessionKnown || !areLanguagesKnown) return;
    // Step 2: only the page the visit started on counts, once in each interface language.
    const arrival = `${interfaceLanguage} ${pathname}`;
    if (!isFirstPage || arrivedAt.current === arrival) return;
    arrivedAt.current = arrival;
    // Step 3: only a signed-out visitor with no language chosen.
    if (userId !== null || hasDeviceLanguage()) return;
    const step = arrivalStep(pageLanguageOf(pathname), interfaceLanguage, openLanguages);
    // Step 4: the interface takes the address's language, or the address the interface's.
    if (step.kind === 'adopt') void i18n.changeLanguage(step.language);
    if (step.kind === 'move') {
      void navigate(`/${step.language}${pathname}${search}${hash}`, { replace: true });
    }
  }, [
    pathname,
    search,
    hash,
    isFirstPage,
    isSessionKnown,
    areLanguagesKnown,
    userId,
    openLanguages,
    interfaceLanguage,
    i18n,
    navigate,
  ]);
}

/**
 * The layout: keeps the language and the address in step on arrival, then shows the page itself.
 *
 * @returns the child route
 */
export function AppPageLanguageLayout() {
  const { pathname, key } = useLocation();
  // React Router gives the location the visit opened on the key "default"; every in-app
  // navigation gets a new one.
  useAddressLanguageOnArrival(pathname, key === 'default');
  return <Outlet />;
}
