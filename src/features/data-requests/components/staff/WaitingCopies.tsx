/**
 * WaitingCopies: the data copies of banned people that wait for a staff check, first due first
 * (S1-E13-13; Oscar, BUILD ORDER, and Vera, PRIVACY, 23 Dec 2026; GDPR art. 12(3): one month).
 *
 * Who shows it: StaffDataRequestsPage and ModerationQueuePage, because support do one kind of check and
 * safeguarding moderators the other. What it calls: useWaitingCopies(). It draws nothing when nothing
 * waits. A copy leaves the list by itself once staff send the link or plan the deletion.
 */
import { Link } from 'react-router';

import { LabelRows } from '@/components/ui/LabelRows';
import { Notice } from '@/components/ui/Notice';
import { romaniaNowFields } from '@/lib/romania-time';

import type { WaitingCopy } from '../../api/waitingCopies';
import { useDataRequestWords } from '../../hooks/useDataRequestWords';
import { useWaitingCopies } from '../../hooks/useWaitingCopies';
import { urgencyOf } from '../../lib/dataRequestDates';
import { useDataRequestsTranslation } from '../../registerDataRequestsTranslations';

import { DataRequestSection } from './DataRequestSection';
import { DataRequestUrgencyPill } from './DataRequestUrgencyPill';

/**
 * Why a copy is due, as a link to the data request where this role can open it.
 *
 * @returns the words or the link
 */
function OwedFor({ copy }: { copy: WaitingCopy }) {
  const { t } = useDataRequestsTranslation();
  const words = t(`waitingCopies.owedFor.${copy.owedFor}`, { reference: copy.requestReference });
  if (copy.requestId === null) return words;
  return (
    <Link to={`/staff/data-requests/${copy.requestId}`} className="text-link underline">
      {words}
    </Link>
  );
}

/**
 * One copy: whose, what to check, why it is due and when.
 *
 * @returns the card
 */
function WaitingCopyCard({ copy }: { copy: WaitingCopy }) {
  const { t } = useDataRequestsTranslation();
  const words = useDataRequestWords();
  const today = romaniaNowFields(new Date()).date;
  const due = { deadline: copy.dueOn, urgency: urgencyOf(copy.dueOn, today) };
  return (
    <li className="rounded-card border border-border bg-surface p-4">
      <Link
        to={`/staff/users/${copy.userId}`}
        className="font-semibold break-words text-link underline"
        aria-label={t('waitingCopies.openAccount', { handle: copy.handle })}
      >
        @{copy.handle}
      </Link>
      <LabelRows
        rows={[
          {
            label: t('waitingCopies.columns.check'),
            value: copy.checks.map((check) => (
              <span key={check} className="block">
                {t(`waitingCopies.checks.${check}`)}
              </span>
            )),
          },
          { label: t('waitingCopies.columns.owedFor'), value: <OwedFor copy={copy} /> },
          { label: t('waitingCopies.columns.due'), value: words.date(copy.dueOn) },
          {
            label: t('waitingCopies.columns.status'),
            value: <DataRequestUrgencyPill request={due} />,
          },
        ]}
      />
    </li>
  );
}

/**
 * Renders the list.
 *
 * @returns the section, an error, or nothing
 */
export function WaitingCopies() {
  const { t } = useDataRequestsTranslation();
  const { copies, loadFailed } = useWaitingCopies();
  if (loadFailed) return <Notice tone="error">{t('waitingCopies.loadFailed')}</Notice>;
  if (copies.length === 0) return null;
  return (
    <DataRequestSection id="waiting-copies" heading={t('waitingCopies.heading')}>
      <p className="m-0 text-ink-muted">{t('waitingCopies.intro')}</p>
      <ul className="m-0 flex list-none flex-col gap-4 p-0">
        {copies.map((copy) => (
          <WaitingCopyCard key={copy.userId} copy={copy} />
        ))}
      </ul>
    </DataRequestSection>
  );
}
