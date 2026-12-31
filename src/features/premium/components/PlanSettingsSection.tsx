/**
 * PlanSettingsSection: the Plan part of Settings (NEWLOOK-12a, board J27): the member's own plan
 * (free Pro, or Free), the "Free while we test" notice, and Compare plans, which opens
 * the table of plans with the prices of 2 Dec 2026.
 *
 * Who shows it: SettingsGroupPanel, in the Plan group of /settings.
 * What it calls: useMyPremium() (my_premium(): proUntil, proReason, openToAll) and
 * PlanCompareTable.
 * Free Pro starts when plans open (S1-E2-33; Robert, 28 Dec 2026), so until then the line says that
 * instead of an end date.
 * No buy button anywhere: there are no payments until the company exists (Robert, 2 Dec 2026).
 */
import { useState } from 'react';

import { Notice } from '@/components/ui/Notice';
import { SettingsBox } from '@/components/ui/SettingsBox';
import { buttonStyles } from '@/components/ui/buttonStyles';
import { dateLocaleFor } from '@/lib/romania-time';

import type { Premium } from '../api/premium';
import { useMyPremium } from '../hooks/usePremium';
import { usePremiumTranslation } from '../registerPremiumTranslations';

import { PlanCompareTable } from './PlanCompareTable';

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
  const [isComparing, setComparing] = useState(false);
  return (
    <SettingsBox id="plan" heading={t('plan.heading')} hint={t('plan.hint')}>
      {loadFailed && <Notice tone="error">{t('plan.loadFailed')}</Notice>}
      {premium !== undefined && <CurrentPlan premium={premium} />}
      {premium?.openToAll === true && (
        <p className="m-0 type-body text-ink">
          <b className="font-semibold">{t('freeWhileTesting')}</b> {t('plan.openToAll')}
        </p>
      )}
      <div className="flex flex-col gap-4">
        <div className="flex flex-wrap items-center justify-between gap-3">
          <div className="flex flex-col gap-1">
            <p className="m-0 type-label font-semibold text-ink-heading">
              {t('plan.compareTitle')}
            </p>
            <p className="m-0 type-meta text-ink-muted">{t('plan.compareHint')}</p>
          </div>
          {/* Opens the table in place; a quiet button, as nothing can be bought (J27). */}
          <button
            type="button"
            aria-expanded={isComparing}
            aria-controls="plan-compare"
            onClick={() => setComparing((open) => !open)}
            className={buttonStyles({ variant: 'secondary' })}
          >
            {t('plan.compare')}
          </button>
        </div>
        {isComparing && <PlanCompareTable />}
      </div>
    </SettingsBox>
  );
}
