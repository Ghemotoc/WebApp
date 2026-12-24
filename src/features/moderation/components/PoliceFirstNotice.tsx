/**
 * PoliceFirstNotice: what the police need before a decision about a suspected image is reversed (story
 * S1-E10-29; Nora, SAFETY, 23 Dec 2026).
 *
 * "Someone else used the account" waits for the police report and for the end of a request to wait,
 * because the person who uploaded the picture may still read the account. "It was not such an image" is
 * never held back; staff only read that they call the police first. The database refuses the first one
 * itself (refuse_reversal_before_police()); this notice says so before the button.
 * Who shows it: ReversalForm and AbuseImageReversal (a request that waits). What it calls: nothing.
 */
import { useTranslation } from 'react-i18next';

import { Notice } from '@/components/ui/Notice';

import type { AbuseImageReversal, ReversalOutcome } from '../api/abuseImageReversal';
import { reversalDateTexts } from '../lib/reversalDateTexts';

/** What the notice needs. */
interface PoliceFirstNoticeProps {
  reversal: AbuseImageReversal;
  /** The answer chosen, or null before one is. */
  outcome: ReversalOutcome | null;
}

/**
 * Renders the notice, or nothing when the police don't hold this answer back.
 *
 * @returns the notice, or null
 */
export function PoliceFirstNotice({ reversal, outcome }: PoliceFirstNoticeProps) {
  const { t, i18n } = useTranslation('moderation');
  const { reportedToPolice, policeWaitUntil } = reversal;
  if (outcome === null) return null;
  const needsReport = outcome === 'other_uploader' && !reportedToPolice;
  if (!needsReport && policeWaitUntil === null) return null;
  const { dayText } = reversalDateTexts(i18n.language);
  return (
    <Notice tone="warning">
      <div className="flex flex-col gap-2">
        {needsReport && <p className="m-0">{t('reversal.policeFirst.report')}</p>}
        {policeWaitUntil !== null && (
          <p className="m-0">
            {t(`reversal.policeFirst.wait.${outcome}`, { date: dayText(policeWaitUntil) })}
          </p>
        )}
      </div>
    </Notice>
  );
}
