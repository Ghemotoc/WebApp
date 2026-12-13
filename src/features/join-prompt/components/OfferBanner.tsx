/**
 * OfferBanner: the slim lilac strip above the top bar that tells visitors about the early-member
 * offer and links to the Plans page (bundle PLANS-1, board A10c of the website new look, canvas
 * V61 and V78).
 *
 * Rules (Robert, 12 Dec 2026): visitors only, never on a member's pages (no plan copy in the
 * member flow); one line and "See plans" → /c/plans; it hides itself after the line's end date
 * (31 January 2027 for the first line); staff edit the words and the end date in Staff › Website ›
 * Offer banner, stored with the join prompt's promotion line. The offer_banner flag switches it off
 * everywhere at once. The × ("Hide this notice") hides the line on this device until staff write a
 * new one.
 * Who shows it: AppLayout, above the header on every public page.
 * What it calls: useSession and useFeatureFlags (who is looking), useOfferBanner (the words) and
 * lib/hiddenOfferBanner.ts (the ×).
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { CrossIcon } from '@/components/icons/CrossIcon';
import { useSession } from '@/features/auth/hooks/useSession';
import { useFeatureFlags } from '@/features/flags/hooks/useFeatureFlags';

import { useOfferBanner } from '../hooks/useOfferBanner';
import { readHiddenOfferBanner, saveHiddenOfferBanner } from '../lib/hiddenOfferBanner';

/** Where "See plans" goes: the Plans landing page (board A10b). */
export const plansPageAddress = '/c/plans';

/**
 * Whether the banner may show: a visitor who isn't logged in, once the session is known (so a
 * member never sees it flash), while staff have the flag on.
 *
 * @returns true for a visitor with the flag on
 */
function useIsVisitorWithBanner(): boolean {
  const { userId, isKnown } = useSession();
  const { isOn } = useFeatureFlags();
  return isKnown && userId === null && isOn('offer_banner', false);
}

/**
 * Renders the strip, or nothing for a member, while the flag is off, when no line is live or when
 * the visitor hid this line.
 *
 * @returns the strip, or nothing
 */
export function OfferBanner() {
  const { t, i18n } = useTranslation();
  const isWanted = useIsVisitorWithBanner();
  // Step 1: the line in the interface language ("ro", "en"), read only for a visitor.
  const languageCode = (i18n.resolvedLanguage ?? 'en').split('-')[0] ?? 'en';
  const words = useOfferBanner(isWanted, languageCode);
  // Step 2: the line this device hid, if any; a new line from staff shows again.
  const [hiddenWords, setHiddenWords] = useState(readHiddenOfferBanner);
  if (!isWanted || words === null || words === hiddenWords) return null;
  return (
    <section
      aria-label={t('shell.offerBanner.label')}
      className="relative flex min-h-12 flex-wrap items-center justify-center gap-x-4 gap-y-1 bg-hero py-2 pr-12 pl-4 text-center type-label text-ink sm:px-16"
    >
      <p className="m-0">{words}</p>
      <Link to={plansPageAddress} className="font-semibold text-link underline">
        {t('shell.offerBanner.seePlans')}
      </Link>
      {/* Board A10c: the × at the right; 32 px, so it is an easy target (WCAG 2.5.8). */}
      <button
        type="button"
        aria-label={t('shell.offerBanner.hide')}
        className="absolute top-1/2 right-2 inline-flex size-8 -translate-y-1/2 items-center justify-center rounded-field text-ink-muted hover:text-ink-heading sm:right-6"
        onClick={() => {
          saveHiddenOfferBanner(words);
          setHiddenWords(words);
        }}
      >
        <CrossIcon size={16} />
      </button>
    </section>
  );
}
