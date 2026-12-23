/**
 * ManualAgeChecksPage: /staff/users/age-checks, the open manual age checks (story S1-E2-08, part
 * 08b; board AdminUsers 8.5, the manual age checks panel, as a tab under Users; board-fixes:
 * "Manual age checks panel showing the year of birth with the age group").
 *
 * Who shows it: the router, inside StaffLayout. The database refuses anyone but owner, admin and
 * moderator (admin_manual_age_checks()), and the page says so.
 * What it calls: registerModerationTranslations (for ReasonForm), useManualAgeChecks →
 * api/manualAgeChecks.ts, and useAgeDecisions for the accounts that wait for a decision (S1-E2-32).
 * Opening the page logs each year of birth shown. Plain components, no
 * doodles.
 */
import { useTranslation } from 'react-i18next';

import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { registerModerationTranslations } from '@/features/moderation/registerModerationTranslations';

import { useAgeDecisions } from '../../hooks/useAgeDecisions';
import { useManualAgeChecks } from '../../hooks/useManualAgeChecks';
import { UsersTabs } from '../users/UsersTabs';

import { AgeDecisionsWaiting } from './AgeDecisionsWaiting';
import { ManualAgeCheckCard } from './ManualAgeCheckCard';

/** useManualAgeChecks's result, passed down once. */
type ManualChecks = ReturnType<typeof useManualAgeChecks>;
/** useAgeDecisions's result, passed down once. */
type Decisions = ReturnType<typeof useAgeDecisions>;

/**
 * What goes under the heading: a refusal, an error, nothing to do, or the requests and the accounts
 * that wait for a decision.
 *
 * @returns the page's body
 */
function ManualChecksBody({ checks, decisions }: { checks: ManualChecks; decisions: Decisions }) {
  const { t } = useTranslation('staff');
  if (checks.loadFailure === 'not_allowed') {
    return <p className="m-0 text-ink-muted">{t('manualChecks.notAllowed')}</p>;
  }
  if (checks.loadFailure !== null) {
    return <Notice tone="error">{t(`manualChecks.failures.${checks.loadFailure}`)}</Notice>;
  }
  if (checks.isLoading || decisions.isLoading) return null;
  const isNobodyWaiting = decisions.accounts.length === 0 && !decisions.loadFailed;
  if (checks.requests.length === 0 && isNobodyWaiting)
    return <p className="m-0 text-ink-muted">{t('manualChecks.none')}</p>;
  return (
    <>
      {checks.decideFailure !== null && (
        <Notice tone="error">{t(`manualChecks.failures.${checks.decideFailure}`)}</Notice>
      )}
      <ul className="m-0 flex list-none flex-col gap-4 p-0">
        {checks.requests.map((request) => (
          <ManualAgeCheckCard
            key={request.requestId}
            request={request}
            isDeciding={checks.isDeciding}
            onDecide={checks.decide}
          />
        ))}
      </ul>
      {decisions.loadFailed ? (
        <Notice tone="error">{t('manualChecks.waiting.loadFailed')}</Notice>
      ) : (
        <AgeDecisionsWaiting accounts={decisions.accounts} />
      )}
    </>
  );
}

/**
 * Renders the page.
 *
 * @returns the manual age checks screen
 */
export function ManualAgeChecksPage() {
  // The decision form reuses the moderation feature's ReasonForm, so its texts are added first.
  const { i18n } = useTranslation();
  registerModerationTranslations(i18n);
  const { t } = useTranslation('staff');
  const checks = useManualAgeChecks();
  const decisions = useAgeDecisions();
  return (
    <PageContainer className="flex flex-col gap-6 pt-12 pb-8">
      <title>{t('manualChecks.documentTitle')}</title>
      <div className="flex max-w-[720px] flex-col gap-2">
        <h1 className="m-0 type-title text-ink-heading">{t('manualChecks.heading')}</h1>
        <p className="m-0 text-ink-muted">{t('manualChecks.intro')}</p>
      </div>
      <UsersTabs />
      <div className="flex max-w-[860px] flex-col gap-4">
        <ManualChecksBody checks={checks} decisions={decisions} />
      </div>
    </PageContainer>
  );
}
