/**
 * ManualDecisionForm: the decision on one manual age check: the outcome, then the reason the
 * person will read (story S1-E2-08, part 08b; criterion 8).
 *
 * When the member sent a document and the account's date of birth is wrong, staff type the date the
 * document shows, and it is corrected in the same step (S1-E2-28).
 *
 * Who shows it: ManualAgeCheckCard. What it calls: onDecide(change), which
 * useManualAgeChecks sends to admin_decide_manual_age_check(). How staff verify an age by hand is
 * OPEN (story S1-E2-08), so the form records only the outcome and the reason.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { DateTimeField } from '@/components/ui/DateTimeField';
import { Select } from '@/components/ui/Select';
import { ReasonForm } from '@/features/moderation/components/ReasonForm';

import type { ManualDecision, ManualDecisionChange } from '../../api/manualAgeChecks';
import { ageFromDate } from '../../lib/ageFromDate';

/** The decisions, in the order the drop-down lists them. */
const decisions: ManualDecision[] = ['passed_18', 'passed_13', 'refused'];

/** What the form needs. */
export interface ManualDecisionFormProps {
  requestId: string;
  /** Staff asked for the document to correct the date of birth, so a pass needs the date. */
  isForBirthDate: boolean;
  /** A document came, so there is a date to read. */
  hasProof: boolean;
  isBusy: boolean;
  onDecide: (change: ManualDecisionChange) => Promise<unknown>;
  onCancel: () => void;
}

/**
 * The date of birth the document shows, with the age it gives.
 *
 * @returns the date box
 */
function DocumentDateField({
  requestId,
  isForBirthDate,
  value,
  onChange,
}: Pick<ManualDecisionFormProps, 'requestId' | 'isForBirthDate'> & {
  value: string;
  onChange: (value: string) => void;
}) {
  const { t } = useTranslation('staff');
  const age = ageFromDate(value);
  // Until a date is typed, the note says when one is wanted.
  const emptyNote = isForBirthDate
    ? t('manualChecks.dateNeededNote')
    : t('manualChecks.dateOptionalNote');
  return (
    <DateTimeField
      id={`manual-birth-date-${requestId}`}
      isDateOnly
      dateLabel={t('manualChecks.documentDate')}
      note={age === null ? emptyNote : t('users.details.birthDateAge', { age })}
      value={{ date: value, time: '' }}
      onChange={(typed) => onChange(typed.date)}
    />
  );
}

/**
 * Renders the form.
 *
 * @returns the outcome drop-down, the date when there is a document, and the reason with its buttons
 */
export function ManualDecisionForm({
  requestId,
  isForBirthDate,
  hasProof,
  isBusy,
  onDecide,
  onCancel,
}: ManualDecisionFormProps) {
  const { t } = useTranslation('staff');
  const [decision, setDecision] = useState<ManualDecision>('passed_18');
  const [birthDate, setBirthDate] = useState('');
  // A refusal changes no date, and without a document there is none to read.
  const takesDate = hasProof && decision !== 'refused';

  return (
    <div className="flex flex-col gap-3">
      <Select
        id={`manual-decision-${requestId}`}
        label={t('manualChecks.decision')}
        isLabelVisible
        placement="form"
        value={decision}
        onChange={(value) => setDecision(decisions.find((choice) => choice === value) ?? 'refused')}
        options={decisions.map((choice) => ({
          value: choice,
          label: t(`manualChecks.decisions.${choice}`),
        }))}
      />
      {takesDate && (
        <DocumentDateField
          requestId={requestId}
          isForBirthDate={isForBirthDate}
          value={birthDate}
          onChange={setBirthDate}
        />
      )}
      <ReasonForm
        id={`manual-reason-${requestId}`}
        label={t('manualChecks.reason')}
        hint={t('manualChecks.reasonHint')}
        confirmLabel={t('manualChecks.save')}
        isBusy={isBusy}
        onConfirm={(reason) =>
          onDecide({
            requestId,
            decision,
            reason,
            correctedBirthDate: takesDate && birthDate !== '' ? birthDate : null,
          })
        }
        onCancel={onCancel}
      />
    </div>
  );
}
