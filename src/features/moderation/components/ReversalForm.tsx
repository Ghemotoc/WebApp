/**
 * ReversalForm: what was wrong with the decision, and why (story S1-E10-29; Laura, LEGAL, 23 Dec 2026).
 *
 * Neither answer is chosen beforehand, because they lead to different results: a picture that isn't abuse
 * comes back and its record is deleted; a wrong uploader gets the account back, and the picture stays gone.
 * Who shows it: AbuseImageReversal. What it calls: PoliceFirstNotice and the onConfirm it is
 * given. The button stays pressable while the police come first: the database answers, so a page opened
 * before the report was logged still works.
 */
import { useState, type FormEvent } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { FieldProblem } from '@/components/ui/FieldProblem';
import { Notice } from '@/components/ui/Notice';
import { Textarea } from '@/components/ui/Textarea';
import { errorShownByHook } from '@/lib/errorShownByHook';

import type { AbuseImageReversal, ReversalOutcome } from '../api/abuseImageReversal';

import { PoliceFirstNotice } from './PoliceFirstNotice';

/** The two answers, in the order shown. */
const outcomes: readonly ReversalOutcome[] = ['not_abuse_image', 'other_uploader'];

/** The longest reason the database takes. */
const longestReason = 1000;

/** What the form needs. */
export interface ReversalFormProps {
  reversal: AbuseImageReversal;
  isBusy: boolean;
  onConfirm: (outcome: ReversalOutcome, reason: string) => Promise<unknown>;
  onCancel: () => void;
}

/** What the two answers need. */
interface OutcomeChoiceProps {
  chosen: ReversalOutcome | null;
  hasProblem: boolean;
  onChoose: (outcome: ReversalOutcome) => void;
}

/**
 * "What was wrong?" as two radio buttons, each with what happens next.
 *
 * @returns the fieldset
 */
function OutcomeChoice({ chosen, hasProblem, onChoose }: OutcomeChoiceProps) {
  const { t } = useTranslation('moderation');
  return (
    <fieldset
      className="m-0 flex flex-col gap-2 border-0 p-0"
      aria-describedby={hasProblem ? 'reversal-outcome-error' : undefined}
      aria-invalid={hasProblem ? true : undefined}
    >
      <legend className="mb-2 p-0 type-body font-semibold text-ink">
        {t('reversal.outcomeLabel')}
      </legend>
      {outcomes.map((outcome) => (
        <div key={outcome} className="flex items-start gap-3">
          <input
            type="radio"
            id={`reversal-${outcome}`}
            name="reversal-outcome"
            className="mt-1 size-5 shrink-0"
            aria-describedby={`reversal-${outcome}-result`}
            checked={chosen === outcome}
            onChange={() => onChoose(outcome)}
          />
          <div className="flex flex-col">
            <label htmlFor={`reversal-${outcome}`} className="font-semibold text-ink">
              {t(`reversal.outcomes.${outcome}`)}
            </label>
            <span id={`reversal-${outcome}-result`} className="text-ink-muted">
              {t(`reversal.results.${outcome}`)}
            </span>
          </div>
        </div>
      ))}
      <FieldProblem id="reversal-outcome-error" isShown={hasProblem}>
        {t('reversal.outcomeMissing')}
      </FieldProblem>
    </fieldset>
  );
}

/**
 * Renders the form.
 *
 * @returns the two answers, the reason, what else to know and the buttons
 */
export function ReversalForm({ reversal, isBusy, onConfirm, onCancel }: ReversalFormProps) {
  const { t } = useTranslation('moderation');
  const [outcome, setOutcome] = useState<ReversalOutcome | null>(null);
  const [reason, setReason] = useState('');
  const [wasSent, setWasSent] = useState(false);

  /** Sends once both are there; a refusal shows from the hook's state. */
  async function submit(event: FormEvent) {
    event.preventDefault();
    setWasSent(true);
    if (outcome === null || reason.trim() === '') return;
    await onConfirm(outcome, reason.trim()).catch(errorShownByHook);
  }

  const reasonProblem = wasSent && reason.trim() === '' ? t('reversal.reasonMissing') : undefined;
  return (
    <form noValidate onSubmit={submit} className="flex max-w-[640px] flex-col gap-4">
      <OutcomeChoice
        chosen={outcome}
        hasProblem={wasSent && outcome === null}
        onChoose={setOutcome}
      />
      {reversal.otherCases.length > 0 && (
        <Notice tone="warning">
          {t('reversal.otherCases', { references: reversal.otherCases.join(', ') })}
        </Notice>
      )}
      <Textarea
        id="reversal-reason"
        label={t('reversal.reasonLabel')}
        hint={t('reversal.reasonHint')}
        errorMessage={reasonProblem}
        maxLength={longestReason}
        value={reason}
        onChange={(event) => setReason(event.target.value)}
      />
      <PoliceFirstNotice reversal={reversal} outcome={outcome} />
      {reversal.needsOtherPerson && (
        <p className="m-0 text-ink-muted">{t('reversal.needsOtherPerson')}</p>
      )}
      <ButtonRow>
        <Button type="submit" disabled={isBusy}>
          {t(reversal.needsOtherPerson ? 'reversal.ask' : 'reversal.confirmNow')}
        </Button>
        <Button variant="secondary" onClick={onCancel}>
          {t('reason.cancel')}
        </Button>
      </ButtonRow>
    </form>
  );
}
