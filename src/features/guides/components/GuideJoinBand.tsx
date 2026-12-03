/**
 * GuideJoinBand: the sign-up band at the foot of every guide, for visitors only (story GUIDES-2;
 * board A14; Robert, 28 Nov 2026).
 *
 * A deep plum band with "Write the next chapter here", one line and the button "Join" ("Join the
 * waitlist" while the waiting list is on). Signed-in members never see it: Try it already offers
 * them "Start a draft". The words are interface text in the locale files, so staff can change them
 * from Interface text (S1-E11-18). Text on the dark band is white (DoD, Robert 27 Nov 2026), and
 * its button takes the band's own first-button look (BandButtons' dark tone).
 * Pressing Join counts guide_signup_started for the guide (GUIDES-6; docs/analytics-events.md).
 * Who shows it: GuidePage. What it calls: useSession, useFeatureFlags, trackEvent.
 */
import { Link } from 'react-router';

import { useSession } from '@/features/auth/hooks/useSession';
import { useFeatureFlags } from '@/features/flags/hooks/useFeatureFlags';
import { trackEvent } from '@/lib/analytics/track';

import { useGuidesTranslation } from '../registerGuidesTranslations';

/**
 * Renders the band, or nothing for a signed-in member.
 *
 * @param props.guideKey - the guide's address, for the daily total of sign-ups it started
 * @returns the section or null
 */
export function GuideJoinBand({ guideKey }: { guideKey: string }) {
  const { t } = useGuidesTranslation();
  const { userId } = useSession();
  const flags = useFeatureFlags();
  if (userId !== null) return null;
  // The waiting list (WAITLIST-1): while it is on, joining puts the visitor on it.
  const label = flags.isOn('waitlist', false) ? t('guides.joinWaitlist') : t('guides.join');
  return (
    <section
      aria-labelledby="guide-join-heading"
      className="flex flex-col gap-4 rounded-card bg-primary glass-band-deep p-6 sm:p-12"
    >
      <h2
        id="guide-join-heading"
        className="m-0 font-heading type-heading font-bold text-on-primary"
      >
        {t('guides.joinHeading')}
      </h2>
      <p className="m-0 type-long text-on-primary">{t('guides.joinLine')}</p>
      <Link
        to="/sign-up"
        onClick={() => trackEvent('guide_signup_started', { guide: guideKey })}
        className="inline-flex h-11 items-center self-start rounded-full bg-gold px-6 type-label font-semibold text-on-gold no-underline band-first-on-dark hover:opacity-90"
      >
        {label}
      </Link>
    </section>
  );
}
