/**
 * PlanSettingsSection: the Plan part of Settings (NEWLOOK-12a, board J27): the member's own plan
 * (free Pro, or Free), the "Free while we test" notice, and Compare plans, a link to the Plans page
 * (S1-E20-14: the plans are compared in one place, so the two can't say different things).
 *
 * Who shows it: SettingsGroupPanel, in the Plan group of /settings.
 * What it calls: useMyPremium() (my_premium(): proUntil, proReason, openToAll).
 * Free Pro starts when plans open (S1-E2-33; Robert, 28 Dec 2026), so until then the line says that
 * instead of an end date.
 * No buy button anywhere: there are no payments until the company exists (Robert, 2 Dec 2026).
 */
import { Link } from 'react-router';

import { Notice } from '@/components/ui/Notice';
import { SettingsBox } from '@/components/ui/SettingsBox';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { dateLocaleFor } from '@/lib/romania-time';

import type { Premium } from '../api/premium';
import { useMyPremium } from '../hooks/usePremium';
import { usePremiumTranslation } from '../registerPremiumTranslations';

/** The Plans page (the same address as plansPageAddress in OfferBanner; see HelpPlansBox). */
const plansPageAddress = '/c/plans';

/**
 * The line under free Pro: why the member has it and when it starts or ends.
 *
 * @param premium - what my_premium() said
 * @returns the words in the reader's language, or '' without free Pro
 */
function useFreeProLine(premium: Premium): string {
  const { t, i18n } = usePremiumTranslation();
  // Step 1: no free Pro, no line.
  if (premium.proReason === null) return '';
  // Step 2: plans are not open, so nobody knows the end yet (Terms 1.2, section 12).
  if (premium.proUntil === null) return t(`plan.whyUntilPlansOpen.${premium.proReason}`);
  // Step 3: plans are open: the day free Pro ends.
  const until = new Intl.DateTimeFormat(dateLocaleFor(i18n.language), { dateStyle: 'long' }).format(
    new Date(premium.proUntil),
  );
  return t(`plan.why.${premium.proReason}`, { date: until });
}

/**
 * The line that names the member's plan and, for free Pro, why and from or until when.
 *
 * @param premium - what my_premium() said
 * @returns the plan's name and its meta line
 */
function CurrentPlan({ premium }: { premium: Premium }) {
  const { t } = usePremiumTranslation();
  const freeProLine = useFreeProLine(premium);
  // Step 1: no Pro (or it has ended): the Free plan.
  if (premium.proReason === null) {
    return <p className="m-0 type-label font-semibold text-ink-heading">{t('plan.free')}</p>;
  }
  // Step 2: free Pro from an invitation (24 months) or from joining by 31 Jan 2027 (12 months).
  return (
    <div className="flex flex-col gap-1">
      <p className="m-0 type-label font-semibold text-ink-heading">
        {t(`plan.pro.${premium.proReason}`)}
      </p>
      <p className="m-0 type-meta text-ink-muted">{freeProLine}</p>
    </div>
  );
}

/**
 * Renders the section.
 *
 * @returns the Plan box
 */
export function PlanSettingsSection() {
  const { t } = usePremiumTranslation();
  const { premium, loadFailed } = useMyPremium();
  return (
    <SettingsBox id="plan" heading={t('plan.heading')} hint={t('plan.hint')}>
      {loadFailed && <Notice tone="error">{t('plan.loadFailed')}</Notice>}
      {premium !== undefined && <CurrentPlan premium={premium} />}
      {premium?.openToAll === true && (
        <p className="m-0 type-body text-ink">
          <b className="font-semibold">{t('freeWhileTesting')}</b> {t('plan.openToAll')}
        </p>
      )}
      {/* A quiet button: nothing can be bought (J27). */}
      <Link to={plansPageAddress} className={buttonClassName({ variant: 'secondary' }, 'w-fit')}>
        {t('plan.compare')}
      </Link>
    </SettingsBox>
  );
}
