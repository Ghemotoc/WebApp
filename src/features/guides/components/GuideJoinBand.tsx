/**
 * GuideJoinBand: the sign-up band at the foot of every guide, for visitors only (story GUIDES-2;
 * Robert, 28 Nov 2026; redrawn in NEWLOOK-4d to board A14 .vband of the website new look).
 *
 * The lilac hero box (the top bar's lilac with its edge; #141416 at night) with "Write the next
 * chapter here", one line, and a large quiet button "Join free" at the right ("Join the waitlist"
 * while the waiting list is on). Signed-in members never see it: Try it already offers them "Start
 * a draft". The words are interface text in the locale files, so staff can change them from
 * Interface text (S1-E11-18).
 * Pressing Join counts guide_signup_started for the guide (GUIDES-6; docs/analytics-events.md).
 * Who shows it: GuidePage. What it calls: useSession, useFeatureFlags, trackEvent.
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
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
      className="flex flex-col items-start gap-6 rounded-card border border-hero-line bg-hero p-6 sm:flex-row sm:items-center sm:justify-between sm:gap-8 sm:p-10"
    >
      <div className="flex flex-col gap-2">
        <h2 id="guide-join-heading" className="m-0 type-h2 text-ink-heading">
          {t('guides.joinHeading')}
        </h2>
        <p className="m-0 type-body text-ink">{t('guides.joinLine')}</p>
      </div>
      <Link
        to="/sign-up"
        onClick={() => trackEvent('guide_signup_started', { guide: guideKey })}
        className={buttonClassName({ variant: 'secondary', size: 'hero' }, 'shrink-0')}
      >
        {label}
      </Link>
    </section>
  );
}
