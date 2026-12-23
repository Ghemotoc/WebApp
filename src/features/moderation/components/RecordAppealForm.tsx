/**
 * RecordAppealForm: the day an appeal arrived by email and the person's words (S1-E10-30).
 *
 * The button stays pressable: with a field empty it says what is missing beside that field and moves the
 * focus there (definition of done, forms). Who shows it: BanAppealPanel. What it calls: the onRecord it is
 * given (useBanAppeal().record).
 */
import { useId, useState, type FormEvent } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { DateTimeField } from '@/components/ui/DateTimeField';
import { Textarea } from '@/components/ui/Textarea';

import type { EmailedAppeal } from '../api/banAppeal';

/** What the form needs. */
export interface RecordAppealFormProps {
  isSaving: boolean;
  onRecord: (appeal: EmailedAppeal) => void;
  onCancel: () => void;
}

/**
 * Renders the form.
 *
 * @returns the form
 */
export function RecordAppealForm({ isSaving, onRecord, onCancel }: RecordAppealFormProps) {
  const { t } = useTranslation('moderation');
  const fieldId = useId();
  const [receivedOn, setReceivedOn] = useState('');
  const [message, setMessage] = useState('');
  const [wasSent, setWasSent] = useState(false);
  const isDateMissing = receivedOn === '';
  const isMessageMissing = message.trim() === '';

  /** Sends the appeal, or shows and focuses the first empty field. */
  function handleSubmit(event: FormEvent) {
    event.preventDefault();
    setWasSent(true);
    if (isDateMissing || isMessageMissing) {
      const firstEmpty = isDateMissing ? `${fieldId}-received-date` : `${fieldId}-message`;
      document.getElementById(firstEmpty)?.focus();
      return;
    }
    onRecord({ receivedOn, message: message.trim() });
  }

  return (
    <form
      noValidate
      onSubmit={handleSubmit}
      aria-label={t('banAppeal.open')}
      className="flex flex-col gap-4"
    >
      <DateTimeField
        id={`${fieldId}-received`}
        isDateOnly
        dateLabel={t('banAppeal.receivedOn')}
        note={t('banAppeal.receivedOnHint')}
        value={{ date: receivedOn, time: '' }}
        onChange={(typed) => setReceivedOn(typed.date)}
        dateErrorMessage={wasSent && isDateMissing ? t('banAppeal.missing.receivedOn') : undefined}
      />
      <Textarea
        id={`${fieldId}-message`}
        label={t('banAppeal.message')}
        hint={t('banAppeal.messageHint')}
        rows={6}
        maxLength={4000}
        value={message}
        onChange={(event) => setMessage(event.target.value)}
        errorMessage={wasSent && isMessageMissing ? t('banAppeal.missing.message') : undefined}
      />
      <ButtonRow>
        <Button type="submit" disabled={isSaving}>
          {isSaving ? t('banAppeal.saving') : t('banAppeal.confirm')}
        </Button>
        <Button variant="secondary" onClick={onCancel}>
          {t('banAppeal.cancel')}
        </Button>
      </ButtonRow>
    </form>
  );
}
