/**
 * LocalisedWebsiteLayout: the frame of every website page (bundle LOCALISE-1; addresses by
 * language only since LANG-1, Robert, 17 Dec 2026): English at the plain address ("/help"), any
 * other language with its code in front ("/ro/help").
 *
 * What it does, in order:
 * 1. Checks the language is real: English, or a language some market offers. Anything else (a
 *    language no market offers yet) shows the "page not found" page.
 * 2. Keeps the address and the interface in the same language. A signed-out visitor who has not
 *    chosen a language in this browser gets the interface in the address's language for this
 *    visit when the address names one ("/ro/help") and it is open (nothing is saved: a link is
 *    not a choice). That happens once, on arrival: picking a language from the menu afterwards
 *    moves the address instead. At a plain address the browser's language wins (LANG-3; it
 *    chose the interface language when the app started), so a visitor reading in Romanian moves
 *    to "/ro/help"; one reading in English stays. On the page a visit opens on, the app already
 *    starts in the address's language for everyone (S1-E18-25; src/lib/visit-language.ts), so
 *    there is nothing to do here. On a later page, anyone who has chosen a language, or is
 *    signed in (the account's language), keeps the one on screen: the address moves to their language when the
 *    market offers it, so the language menu changes the address too. When the market doesn't
 *    offer their language the page stays as addressed.
 *    The address never moves while another page is opening: right after a log-in the account's
 *    language can arrive late, and the move would cancel the page the person has just opened.
 * 3. Shows the page (the router's child route).
 * Who shows it: the router, around the home page, the help centre, help pages and landing pages.
 * What it calls: useWebsiteMarkets, useSession, src/lib/websitePlace.ts and
 * src/lib/language-preference.ts.
 */
import { useEffect, useRef } from 'react';
import { useTranslation } from 'react-i18next';
import { Outlet, useLocation, useNavigate, useNavigation } from 'react-router';

import { NotFoundPage } from '@/app/shell/NotFoundPage';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { useSession } from '@/features/auth/hooks/useSession';
import { useOpenInterfaceLanguagesState } from '@/features/language/hooks/useOpenInterfaceLanguages';
import { hasDeviceLanguage } from '@/lib/language-preference';
import {
  isKnownPlace,
  olderAddressForward,
  pathAtPlace,
  plainAddressLanguage,
  pathWithoutPlace,
  pageLanguageOf,
  type WebsiteMarket,
  type WebsitePlace,
} from '@/lib/websitePlace';

import { useWebsiteMarkets } from '../hooks/useWebsiteMarkets';

/** What the visitor's own state says about taking a language from an address. */
interface VisitorLanguageState {
  /** The interface language now. */
  interfaceLanguage: string;
  /** True for a signed-out visitor who has not chosen a language in this browser. */
  hasNoChoice: boolean;
  /** The languages the language menu offers. */
  openLanguages: readonly string[];
}

/** The two notes the layout keeps between renders (see useSameLanguage). */
interface ArrivalNotes {
  /** The place this visitor last arrived at. */
  arrivedAt: string | null;
  /** The place whose language the interface is switching to right now. */
  adoptingAt: string | null;
}

/**
 * Decides what to do when the address and the interface may differ in language.
 *
 * @param place - the place in the address
 * @param visitor - the visitor's language state
 * @param notes - the arrival notes; this function updates them
 * @returns 'adopt' (the interface takes the address's language), 'move' (the address follows the
 *   interface) or 'stay'
 */
function languageStepAt(
  place: WebsitePlace,
  visitor: VisitorLanguageState,
  notes: ArrivalNotes,
): 'adopt' | 'move' | 'stay' {
  // Step 1: note the arrival at this place, before anything else can return.
  const placeKey = place.language;
  const isArrival = notes.arrivedAt !== placeKey;
  notes.arrivedAt = placeKey;
  if (place.language === visitor.interfaceLanguage) {
    notes.adoptingAt = null;
    return 'stay';
  }
  // A plain address names no language of its own: it is the English page, and the default.
  const namesLanguage = place.language !== plainAddressLanguage;
  // Step 2: a signed-out visitor with no language chosen, arriving at an address that names its
  // language: the interface takes it, when the language menu offers it (a closed language has no
  // interface text to show yet). This happens on arrival only, and the menu saves a choice before
  // it switches the screen, so a choice made while the page arrives is never switched back.
  const isOpen = visitor.openLanguages.includes(place.language);
  if (isArrival && visitor.hasNoChoice && namesLanguage && isOpen) {
    notes.adoptingAt = placeKey;
    return 'adopt';
  }
  // Step 3: a visitor with no language chosen stays on an address that names its language (a
  // language the menu doesn't offer yet still shows its page, in English where it has no words of
  // its own). At a plain address their browser's language wins (LANG-3): step 4 moves them.
  if (visitor.hasNoChoice && namesLanguage) return 'stay';
  // Step 4: while that switch is under way the address stays; otherwise it follows the interface.
  return notes.adoptingAt === placeKey ? 'stay' : 'move';
}

/**
 * Keeps the address and the interface in the same language (step 2 of the file header).
 *
 * @param markets - the markets list
 * @param place - the place in the address, or null when the address has none or it isn't real
 */
function useSameLanguage(markets: WebsiteMarket[], place: WebsitePlace | null): void {
  const { i18n } = useTranslation();
  const navigate = useNavigate();
  const location = useLocation();
  // True while a page the person opened is still loading; this layout stays on screen until then.
  const isOpeningPage = useNavigation().state !== 'idle';
  const { userId, isKnown: isSessionKnown } = useSession();
  const { languages: openLanguages, isKnown: areLanguagesKnown } = useOpenInterfaceLanguagesState();
  // Kept between renders: the interface takes an address's language once, on arrival, never
  // again when the visitor then picks another language from the menu.
  const notes = useRef<ArrivalNotes>({ arrivedAt: null, adoptingAt: null });
  const interfaceLanguage = i18n.resolvedLanguage ?? '';
  const country = place?.country ?? null;
  const language = place?.language ?? null;
  // Waiting for an opening page is safe: this runs again when it has opened or was cancelled.
  const isReady = isSessionKnown && areLanguagesKnown && !isOpeningPage;
  useEffect(() => {
    if (country === null || language === null || !isReady) return;
    const hasNoChoice = userId === null && !hasDeviceLanguage();
    const step = languageStepAt(
      { country, language },
      { interfaceLanguage, hasNoChoice, openLanguages },
      notes.current,
    );
    if (step === 'stay') return;
    if (step === 'adopt') {
      void i18n.changeLanguage(language);
      return;
    }
    // The address follows the interface language when the market offers it.
    // Move only to a language the website offers; otherwise the page stays as addressed.
    const moved = { country, language: interfaceLanguage };
    if (!isKnownPlace(markets, moved)) return;
    const page = pathWithoutPlace(location.pathname);
    void navigate(`${pathAtPlace(moved, page)}${location.search}${location.hash}`, {
      replace: true,
    });
  }, [
    country,
    language,
    interfaceLanguage,
    isReady,
    userId,
    openLanguages,
    markets,
    i18n,
    navigate,
    location,
  ]);
}

/**
 * Renders the page for a real place, or "page not found".
 *
 * @returns the child route, the not-found page, or nothing while the markets are read
 */
export function LocalisedWebsiteLayout() {
  const { pathname } = useLocation();
  const { markets, isKnown, readFailed } = useWebsiteMarkets();
  // LANG-1: the address names only the language (none = English), never a country.
  const place: WebsitePlace = { country: '', language: pageLanguageOf(pathname) };
  // When the markets can't be read, the page opens anyway: it then shows its last saved copy
  // rather than "not found".
  const isReal = readFailed || isKnownPlace(markets, place);
  // An older "/<country>/<language>/…" address ("/ro/en") is about to forward to its new one: the
  // language it spells first ("ro") is a country, so the interface must not take it on arrival.
  const isOlderAddress = olderAddressForward(pathname) !== null;
  useSameLanguage(markets, isKnown && isReal && !isOlderAddress ? place : null);
  // Grey blocks at the page's height, so the footer never shows first and then jumps (SPEED-2).
  if (!isKnown) return <PagePlaceholder />;
  return isReal ? <Outlet /> : <NotFoundPage />;
}
