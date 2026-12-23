/**
 * PoliceHoldForm: records that the police asked us to wait before the uploader is told (story
 * S1-E10-18, REPORT-1; Nora, SAFETY, 22 Dec 2026: longer than 24 hours "only with a recorded police
 * request", with a name, a reference and an end day).
 *
 * All three are required, and the database refuses a day that is past or over six months away.
 * Who shows it: PoliceReportStep. What it calls: the onConfirm it is given.
 */
import { useState, type FormEvent } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { DateTimeField } from '@/components/ui/DateTimeField';
import { TextInput } from '@/components/ui/TextInput';
import { errorShownByHook } from '@/lib/errorShownByHook';

/** The police's request, as typed. */
export interface PoliceHoldRequest {
  policeName: string;
  policeReference: string;
  /** The last day to wait, "YYYY-MM-DD". */
  waitUntil: string;
}

/** What the form needs. */
export interface PoliceHoldFormProps {
  isBusy: boolean;
  onConfirm: (request: PoliceHoldRequest) => Promise<unknown>;
  onCancel: () => void;
}

/**
 * Renders the three fields and the buttons.
 *
 * @returns the form
 */
export function PoliceHoldForm({ isBusy, onConfirm, onCancel }: PoliceHoldFormProps) {
  const { t } = useTranslation('moderation');
  const [policeName, setPoliceName] = useState('');
  const [policeReference, setPoliceReference] = useState('');
  const [waitUntil, setWaitUntil] = useState('');
  const [wasSent, setWasSent] = useState(false);
  /** The "write this" line under a field left empty. */
  const missing = (value: string) =>
    wasSent && value.trim() === '' ? t('policeReport.fieldMissing') : undefined;

  /** Sends once all three are there; a refusal shows from the hook's state. */
  async function submit(event: FormEvent) {
    event.preventDefault();
    setWasSent(true);
    const request = {
      policeName: policeName.trim(),
      policeReference: policeReference.trim(),
      waitUntil,
    };
    if (Object.values(request).includes('')) return;
    await onConfirm(request).catch(errorShownByHook);
  }

  return (
    <form noValidate onSubmit={submit} className="flex max-w-[480px] flex-col gap-3">
      <TextInput
        id="police-hold-name"
        label={t('policeReport.holdName')}
        errorMessage={missing(policeName)}
        value={policeName}
        onChange={(event) => setPoliceName(event.target.value)}
      />
      <TextInput
        id="police-hold-reference"
        label={t('policeReport.holdReference')}
        errorMessage={missing(policeReference)}
        value={policeReference}
        onChange={(event) => setPoliceReference(event.target.value)}
      />
      <DateTimeField
        id="police-hold"
        isDateOnly
        dateLabel={t('policeReport.holdUntil')}
        dateErrorMessage={missing(waitUntil)}
        value={{ date: waitUntil, time: '' }}
        onChange={(value) => setWaitUntil(value.date)}
      />
      <ButtonRow>
        <Button type="submit" disabled={isBusy}>
          {t('policeReport.holdSave')}
        </Button>
        <Button variant="secondary" onClick={onCancel}>
          {t('reason.cancel')}
        </Button>
      </ButtonRow>
    </form>
  );
}
