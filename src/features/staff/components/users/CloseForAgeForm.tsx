/**
 * CloseForAgeForm: why an account is closed because of age, the words for the person and the staff
 * reason (story S1-E2-32; Laura, LEGAL, 23 Dec 2026; DSA art. 17).
 *
 * Who shows it: CloseForAge. What it calls: onClose(action). The words start as the fixed text in the
 * account's language (setting age_closing_messages) and change with the reason, unless staff wrote in
 * the field. A reason that can't be used yet says why and doesn't send.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { Notice } from '@/components/ui/Notice';
import { Select } from '@/components/ui/Select';
import { Textarea } from '@/components/ui/Textarea';
import { ReasonForm } from '@/features/moderation/components/ReasonForm';
import { useMissingField } from '@/lib/forms/useMissingField';

import type { AgeClosingChoice } from '../../api/ageDecisions';
import type { AccountAction } from '../../api/userManagement';

/** The id of the words for the person, so a press without them moves the focus there. */
const messageFieldId = 'age-closing-message';

/** What the form needs. */
export interface CloseForAgeFormProps {
  choices: AgeClosingChoice[];
  isBusy: boolean;
  onClose: (closing: Extract<AccountAction, { kind: 'close_for_age' }>) => Promise<unknown>;
  onCancel: () => void;
}

/**
 * Renders the form.
 *
 * @returns the reason, what is kept, the words for the person and the staff reason
 */
export function CloseForAgeForm({ choices, isBusy, onClose, onCancel }: CloseForAgeFormProps) {
  const { t } = useTranslation('staff');
  // The first reason that fits now, so the form never opens on one that is refused.
  const [picked, setPicked] = useState(
    () => choices.find((choice) => choice.problem === null) ?? choices[0],
  );
  // null while staff left the fixed text as it is.
  const [ownMessage, setOwnMessage] = useState<string | null>(null);
  const message = ownMessage ?? picked?.message ?? '';
  const missingMessage = useMissingField(message.trim() === '', messageFieldId);
  if (picked === undefined) return null;
  const { reason: ageReason, problem } = picked;

  /** Sends it, unless the reason can't be used yet or the words are missing. */
  async function send(reason: string) {
    if (problem !== null || !missingMessage.isReadyToSend()) return;
    await onClose({ kind: 'close_for_age', ageReason, reason, messageToPerson: message.trim() });
  }

  return (
    <div className="flex flex-col gap-3 rounded-card border border-border bg-surface p-4">
      <p className="m-0 text-ink-muted">{t('users.ageClosing.explain')}</p>
      <Select
        id="age-closing-reason"
        label={t('users.ageClosing.reason')}
        isLabelVisible
        placement="form"
        value={ageReason}
        onChange={(value) => setPicked(choices.find((choice) => choice.reason === value))}
        options={choices.map((choice) => ({
          value: choice.reason,
          label: t(`users.ageClosing.reasons.${choice.reason}`),
        }))}
      />
      {problem === null ? (
        <p className="m-0 text-ink-muted">{t(`users.ageClosing.kept.${ageReason}`)}</p>
      ) : (
        <Notice tone="warning">{t(`users.failures.${problem}`)}</Notice>
      )}
      <Textarea
        id={messageFieldId}
        label={t('users.actions.message')}
        hint={t('users.ageClosing.messageHint')}
        errorMessage={
          missingMessage.isShown ? t('users.failures.person_message_missing') : undefined
        }
        rows={5}
        maxLength={4000}
        value={message}
        onChange={(event) => setOwnMessage(event.target.value)}
      />
      <ReasonForm
        id="age-closing-staff-reason"
        label={t('users.actions.reason')}
        confirmLabel={t('users.ageClosing.confirm')}
        isBusy={isBusy}
        onConfirm={send}
        onCancel={onCancel}
      />
    </div>
  );
}
