/**
 * PoliceToldForm: "Tell the police today that the decision changed", with the day they were told (story
 * S1-E10-29; GDPR art. 19: who received the data hears that it was wrong).
 *
 * The database refuses a day in the future or before the reversal; the hook's state says so.
 * Who shows it: AbuseImageReversal. What it calls: the onConfirm it is given.
 */
import { useState, type FormEvent } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { DateTimeField } from '@/components/ui/DateTimeField';
import { Notice } from '@/components/ui/Notice';
import { errorShownByHook } from '@/lib/errorShownByHook';

/** What the form needs. */
export interface PoliceToldFormProps {
  isBusy: boolean;
  /** Called with the day, "YYYY-MM-DD". */
  onConfirm: (toldOn: string) => Promise<unknown>;
}

/**
 * Renders the reminder and the day.
 *
 * @returns the reminder with its form
 */
export function PoliceToldForm({ isBusy, onConfirm }: PoliceToldFormProps) {
  const { t } = useTranslation('moderation');
  const [toldOn, setToldOn] = useState('');
  const [wasSent, setWasSent] = useState(false);

  /** Sends the day; a refusal shows from the hook's state. */
  async function submit(event: FormEvent) {
    event.preventDefault();
    setWasSent(true);
    if (toldOn === '') return;
    await onConfirm(toldOn).catch(errorShownByHook);
  }

  return (
    <form noValidate onSubmit={submit} className="flex max-w-[480px] flex-col gap-3">
      <Notice tone="warning" title={t('reversal.police.tell')}>
        {t('reversal.police.tellHow')}
      </Notice>
      <DateTimeField
        id="reversal-police-told"
        isDateOnly
        dateLabel={t('reversal.police.day')}
        dateErrorMessage={wasSent && toldOn === '' ? t('reversal.police.dayMissing') : undefined}
        value={{ date: toldOn, time: '' }}
        onChange={(value) => setToldOn(value.date)}
      />
      <ButtonRow>
        <Button type="submit" disabled={isBusy}>
          {t('reversal.police.save')}
        </Button>
      </ButtonRow>
    </form>
  );
}
