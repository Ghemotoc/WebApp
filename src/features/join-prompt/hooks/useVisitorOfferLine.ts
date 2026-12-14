/**
 * useVisitorOfferLine: the early-member offer line for a visitor, shared by the offer banner above
 * the top bar (board A10c) and the closing line above the last Join free on Home, Write and
 * Together (LANDING-FIX-1a; doc "Copy pass": one real deadline, above the button).
 *
 * Rules (Robert, 12 Dec 2026): visitors only, never on a member's pages; staff write the words and
 * the end date in Staff › Website › Offer banner, and the line hides itself after that date
 * (31 January 2027 for the first line); the offer_banner flag switches every copy off at once.
 * Who calls it: components/OfferBanner.tsx and components/OfferClosingLine.tsx.
 * What it calls: useSession, useFeatureFlags and useOfferBanner (one shared read of the line).
 */
import { useTranslation } from 'react-i18next';

import { useSession } from '@/features/auth/hooks/useSession';
import { useFeatureFlags } from '@/features/flags/hooks/useFeatureFlags';

import { useOfferBanner } from './useOfferBanner';

/**
 * Whether the offer may show: a visitor who isn't logged in, once the session is known (so a
 * member never sees it flash), while staff have the flag on.
 *
 * @returns true for a visitor with the flag on
 */
export function useIsVisitorWithOffer(): boolean {
  const { userId, isKnown } = useSession();
  const { isOn } = useFeatureFlags();
  return isKnown && userId === null && isOn('offer_banner', false);
}

/**
 * The offer line live now, in a language.
 *
 * @param language - the copy's language ("en", "ro"); the interface language when left out
 * @returns the words, or null for a member, while the flag is off or when no line is live
 */
export function useVisitorOfferLine(language?: string): string | null {
  const { i18n } = useTranslation();
  const isWanted = useIsVisitorWithOffer();
  // The interface language ("ro", "en") unless the copy around the line is in another one.
  const languageCode = language ?? (i18n.resolvedLanguage ?? 'en').split('-')[0] ?? 'en';
  const words = useOfferBanner(isWanted, languageCode);
  return isWanted ? words : null;
}
