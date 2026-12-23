/**
 * EvidenceActions: what a safeguarding moderator can do with the evidence about a suspected child
 * sexual abuse image (bundle ADMIN-2, part e2b; Robert's brief of 2 Nov 2026, section 4):
 * - change the description for the police (a match from Arachnid Shield starts with a stand-in);
 * - put a legal hold on the evidence, with the police request behind it, or lift it; a request keeps
 *   the IP addresses past their 12 months (EvidenceHoldForm, S1-E10-23);
 * - close the uploader's account for good, which a match needs a person to decide; the person gets
 *   a statement of reasons in their own language, with how to appeal.
 * Each action asks for its text in a small inline form and is written to the audit log.
 * Who shows it: AbuseImageEvidencePanel. What it calls: the change() it is given.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';

import type { AbuseImageEvidence } from '../api/abuseImageEvidence';
import type { useAbuseImageEvidence } from '../hooks/useAbuseImageEvidence';
import { abuseImageMessages } from '../lib/abuseImageMessages';

import { EvidenceHoldForm } from './EvidenceHoldForm';
import { ReasonForm } from './ReasonForm';

/** Which inline form is open. */
type OpenForm = 'describe' | 'hold' | 'lift' | 'close' | null;

/** What the actions need. */
interface EvidenceActionsProps {
  caseId: string;
  evidence: AbuseImageEvidence;
  state: ReturnType<typeof useAbuseImageEvidence>;
}

/**
 * The inline form for the open action.
 *
 * @returns the form, or null when none is open
 */
function ActionForm(props: EvidenceActionsProps & { form: OpenForm; onClose: () => void }) {
  const { t, i18n } = useTranslation('moderation');
  const { evidence, state } = props;
  if (props.form === null) return null;
  if (props.form === 'hold') {
    return (
      <EvidenceHoldForm
        earlierReason={evidence.legalHoldReason ?? ''}
        isBusy={state.isChanging}
        onConfirm={async (reason, policeRequest) => {
          await state.change({
            kind: 'hold',
            evidenceId: evidence.id,
            shouldHold: true,
            reason,
            policeRequest,
          });
          props.onClose();
        }}
        onCancel={props.onClose}
      />
    );
  }
  const actions = {
    describe: (text: string) =>
      state.change({ kind: 'describe', evidenceId: evidence.id, description: text }),
    lift: (text: string) =>
      state.change({
        kind: 'hold',
        evidenceId: evidence.id,
        shouldHold: false,
        reason: text,
        policeRequest: null,
      }),
    // The person reads the account message in their own language.
    close: (text: string) =>
      state.change({
        kind: 'close_account',
        caseId: props.caseId,
        note: text,
        message: abuseImageMessages(i18n.getFixedT, evidence.uploaderLocale).accountMessage,
      }),
  };
  const labels = { describe: 'describeLabel', lift: 'liftReason', close: 'closeNote' } as const;
  const form = props.form;
  return (
    <ReasonForm
      id={`evidence-${form}`}
      label={t(`abuseEvidence.${labels[form]}`)}
      confirmLabel={t('abuseEvidence.confirm')}
      isBusy={state.isChanging}
      onConfirm={async (text) => {
        await actions[form](text);
        props.onClose();
      }}
      onCancel={props.onClose}
    />
  );
}

/**
 * Renders the buttons, the open form and any refusal.
 *
 * @returns the actions
 */
export function EvidenceActions(props: EvidenceActionsProps) {
  const { t } = useTranslation('moderation');
  const [form, setForm] = useState<OpenForm>(null);
  const { evidence } = props;
  // A hold without a police request can still get one; it keeps the addresses (S1-E10-23).
  const canRecordRequest = evidence.policeRequest === null;
  const canClose = !evidence.accountClosed && !evidence.uploaderIsStaff;
  return (
    <div className="flex flex-col gap-3">
      <p className="m-0 type-body text-ink-muted">
        {evidence.accountClosed ? t('abuseEvidence.accountClosed') : t('abuseEvidence.accountOpen')}
      </p>
      {evidence.uploaderIsStaff && (
        <Notice tone="warning">{t('abuseEvidence.accountStaff')}</Notice>
      )}
      {props.state.changeFailure !== null && (
        <Notice tone="error">{t(`failures.${props.state.changeFailure}`)}</Notice>
      )}
      <div className="flex flex-wrap gap-2">
        <Button variant="secondary" onClick={() => setForm('describe')}>
          {t('abuseEvidence.describe')}
        </Button>
        {canRecordRequest && (
          <Button variant="secondary" onClick={() => setForm('hold')}>
            {t(evidence.legalHold ? 'abuseEvidence.addPoliceRequest' : 'abuseEvidence.setHold')}
          </Button>
        )}
        {evidence.legalHold && (
          <Button variant="secondary" onClick={() => setForm('lift')}>
            {t('abuseEvidence.liftHold')}
          </Button>
        )}
        {canClose && (
          <Button variant="destructive" onClick={() => setForm('close')}>
            {t('abuseEvidence.close')}
          </Button>
        )}
      </div>
      <ActionForm {...props} form={form} onClose={() => setForm(null)} />
    </div>
  );
}
