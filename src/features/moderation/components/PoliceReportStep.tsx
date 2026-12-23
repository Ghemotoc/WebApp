/**
 * PoliceReportStep: "Report to the police today" on a case about a suspected child sexual abuse
 * image, with what the uploader's notice waits for (story S1-E10-18, REPORT-1; Nora, SAFETY, 22 and
 * 23 Dec 2026; DSA art. 18).
 *
 * The uploader isn't told anything before the police: their notice leaves when the police report
 * is logged under Referrals with its tick, or 24 hours after the decision whatever happens (DSA art. 17). After
 * that, a missing report shows in the warning colour. If the police ask for more time, their name,
 * reference and last day are recorded here first, and the notice waits until then.
 * Who shows it: AbuseImageEvidencePanel. What it calls: the change() it is given.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import { errorShownByHook } from '@/lib/errorShownByHook';
import { dateLocaleFor } from '@/lib/romania-time';

import type { AbuseImageEvidence, WaitingNotice } from '../api/abuseImageEvidence';
import type { useAbuseImageEvidence } from '../hooks/useAbuseImageEvidence';
import { useNow } from '../hooks/useNow';

import { PoliceHoldForm } from './PoliceHoldForm';

/** The steps to follow, in order; the words are in the locale files. */
const reportSteps = ['danger', 'where', 'wait', 'log'] as const;

/** What the step needs. */
interface PoliceReportStepProps {
  caseId: string;
  evidence: AbuseImageEvidence;
  state: ReturnType<typeof useAbuseImageEvidence>;
}

/**
 * The line that says when the uploader is told, or that they were.
 *
 * @returns the line
 */
function NoticeLine({ notice }: { notice: WaitingNotice }) {
  const { t, i18n } = useTranslation('moderation');
  const locale = dateLocaleFor(i18n.language);
  const moment = new Intl.DateTimeFormat(locale, { dateStyle: 'medium', timeStyle: 'short' });
  if (!notice.isWaiting) {
    const when = moment.format(new Date(notice.sentAt ?? notice.dueAt));
    return <p className="m-0 text-ink-muted">{t('policeReport.noticeSent', { when })}</p>;
  }
  if (notice.policeHoldUntil !== null) {
    // A day without a time: read it as UTC so no time zone moves it to the day before.
    const day = new Intl.DateTimeFormat(locale, { dateStyle: 'medium', timeZone: 'UTC' });
    return (
      <p className="m-0 text-ink-muted">
        {t('policeReport.noticeHeld', {
          when: day.format(new Date(notice.policeHoldUntil)),
          name: notice.policeHoldName,
          reference: notice.policeHoldReference,
        })}
      </p>
    );
  }
  const when = moment.format(new Date(notice.dueAt));
  return <p className="m-0 text-ink-muted">{t('policeReport.noticeWaits', { when })}</p>;
}

/**
 * Recording, or ending, the police's request to wait.
 *
 * @returns the button or the form
 */
function PoliceHold({ caseId, evidence, state }: PoliceReportStepProps) {
  const { t } = useTranslation('moderation');
  const [isAsking, setIsAsking] = useState(false);
  const change = (policeName: string, policeReference: string, waitUntil: string | null) =>
    state.change({ kind: 'hold_notice', caseId, policeName, policeReference, waitUntil });
  if (isAsking) {
    return (
      <PoliceHoldForm
        isBusy={state.isChanging}
        onConfirm={async (request) => {
          await change(request.policeName, request.policeReference, request.waitUntil);
          setIsAsking(false);
        }}
        onCancel={() => setIsAsking(false)}
      />
    );
  }
  const notice = evidence.notice;
  const isHeld = notice !== null && notice.policeHoldUntil !== null;
  return (
    <div className="flex flex-wrap gap-2">
      <Button variant="secondary" onClick={() => setIsAsking(true)}>
        {t(isHeld ? 'policeReport.changeHold' : 'policeReport.hold')}
      </Button>
      {isHeld && (
        <Button
          variant="secondary"
          disabled={state.isChanging}
          // The refusal, if any, shows from the hook's state (EvidenceActions).
          onClick={() => void change('', '', null).catch(errorShownByHook)}
        >
          {t('policeReport.endHold')}
        </Button>
      )}
    </div>
  );
}

/**
 * Renders the step.
 *
 * @returns the step: what to do while no report is logged, and the notice's state
 */
export function PoliceReportStep(props: PoliceReportStepProps) {
  const { t } = useTranslation('moderation');
  const now = useNow();
  const { evidence } = props;
  const { notice, policeReported } = evidence;
  const isLate = !policeReported && notice !== null && new Date(notice.dueAt) <= now;
  return (
    <div className="flex flex-col gap-3">
      <h4 className="m-0 type-body font-semibold text-ink-heading">{t('policeReport.heading')}</h4>
      {policeReported && <p className="m-0 text-ink-muted">{t('policeReport.done')}</p>}
      {isLate && <Notice tone="warning">{t('policeReport.late')}</Notice>}
      {!policeReported && (
        <ol className="m-0 flex flex-col gap-2 pl-4 text-ink-muted">
          {reportSteps.map((step) => (
            <li key={step}>{t(`policeReport.steps.${step}`)}</li>
          ))}
        </ol>
      )}
      {notice !== null && <NoticeLine notice={notice} />}
      {notice?.isWaiting === true && <PoliceHold {...props} />}
    </div>
  );
}
