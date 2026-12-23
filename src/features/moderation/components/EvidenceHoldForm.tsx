/**
 * EvidenceHoldForm: puts a legal hold on the record of a suspected child sexual abuse image, with the
 * police request behind it when there is one (story S1-E10-23; Nora, SAFETY, 23 Dec 2026).
 *
 * A hold keeps the record past its 5 years. It keeps the IP addresses past 12 months only when the
 * police asked for them within that time (Privacy notice 1.2), so the request is recorded with who
 * asked, their reference and the day. All three are needed once the tick is on.
 * Who shows it: EvidenceActions. What it calls: the onConfirm it is given.
 */
import { useState, type FormEvent } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { DateTimeField } from '@/components/ui/DateTimeField';
import { TextInput } from '@/components/ui/TextInput';
import { errorShownByHook } from '@/lib/errorShownByHook';

import type { PoliceRequest } from '../api/abuseImageEvidence';

/** What the form needs. */
export interface EvidenceHoldFormProps {
  /** The reason already recorded, when a hold gets its police request later. */
  earlierReason: string;
  isBusy: boolean;
  onConfirm: (reason: string, policeRequest: PoliceRequest | null) => Promise<unknown>;
  onCancel: () => void;
}

/** Nothing typed yet. */
const emptyRequest: PoliceRequest = { name: '', reference: '', requestedOn: '' };

/** The three fields of the police request, shown once the tick is on. */
function PoliceRequestFields(props: {
  request: PoliceRequest;
  missing: (value: string) => string | undefined;
  onChange: (request: PoliceRequest) => void;
}) {
  const { t } = useTranslation('moderation');
  const { request, missing, onChange } = props;
  return (
    <>
      <TextInput
        id="evidence-hold-police-name"
        label={t('policeReport.holdName')}
        errorMessage={missing(request.name)}
        value={request.name}
        onChange={(event) => onChange({ ...request, name: event.target.value })}
      />
      <TextInput
        id="evidence-hold-police-reference"
        label={t('policeReport.holdReference')}
        errorMessage={missing(request.reference)}
        value={request.reference}
        onChange={(event) => onChange({ ...request, reference: event.target.value })}
      />
      <DateTimeField
        id="evidence-hold-police"
        isDateOnly
        dateLabel={t('abuseEvidence.policeAskedOn')}
        dateErrorMessage={missing(request.requestedOn)}
        value={{ date: request.requestedOn, time: '' }}
        onChange={(value) => onChange({ ...request, requestedOn: value.date })}
      />
    </>
  );
}

/**
 * Renders the reason, the tick, the request's fields and the buttons.
 *
 * @returns the form
 */
export function EvidenceHoldForm(props: EvidenceHoldFormProps) {
  const { t } = useTranslation('moderation');
  const [reason, setReason] = useState(props.earlierReason);
  const [didPoliceAsk, setDidPoliceAsk] = useState(false);
  const [request, setRequest] = useState(emptyRequest);
  const [wasSent, setWasSent] = useState(false);
  /** The "write this" line under a field left empty. */
  const missing = (value: string) =>
    wasSent && value.trim() === '' ? t('policeReport.fieldMissing') : undefined;

  /** Sends once everything asked for is there; a refusal shows from the hook's state. */
  async function submit(event: FormEvent) {
    event.preventDefault();
    setWasSent(true);
    const needed = didPoliceAsk ? [reason, ...Object.values(request)] : [reason];
    if (needed.some((value) => value.trim() === '')) return;
    await props.onConfirm(reason.trim(), didPoliceAsk ? request : null).catch(errorShownByHook);
  }

  return (
    <form noValidate onSubmit={submit} className="flex max-w-[480px] flex-col gap-3">
      <TextInput
        id="evidence-hold-reason"
        label={t('abuseEvidence.holdReason')}
        hint={t('reason.hint')}
        errorMessage={missing(reason)}
        value={reason}
        onChange={(event) => setReason(event.target.value)}
      />
      <label className="flex min-h-11 items-center gap-2 type-body text-ink">
        <input
          type="checkbox"
          className="size-5"
          checked={didPoliceAsk}
          onChange={(event) => setDidPoliceAsk(event.target.checked)}
        />
        {t('abuseEvidence.policeAsked')}
      </label>
      <p className="m-0 type-meta text-ink-muted">{t('abuseEvidence.policeAskedHint')}</p>
      {didPoliceAsk && (
        <PoliceRequestFields request={request} missing={missing} onChange={setRequest} />
      )}
      <ButtonRow>
        <Button type="submit" disabled={props.isBusy}>
          {t('abuseEvidence.confirm')}
        </Button>
        <Button variant="secondary" onClick={props.onCancel}>
          {t('reason.cancel')}
        </Button>
      </ButtonRow>
    </form>
  );
}
