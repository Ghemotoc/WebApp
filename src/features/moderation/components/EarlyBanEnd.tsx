/**
 * EarlyBanEnd: under a live ban, that the person was under 18 and may ask to end it early, and "Keep the
 * ban" for when staff refuse (S1-E13-12; Terms 1.1, section 15; Laura, LEGAL, 23 Dec 2026).
 *
 * The person writes to us, and staff answer that message. "Lift" on the same row is the other answer.
 * Who shows it: AccountSanctions. What it calls: useKeepBan().
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';

import { useKeepBan } from '../hooks/useKeepBan';

import { ReasonForm } from './ReasonForm';

/**
 * Renders the line, the button and its form.
 *
 * @param props.sanctionId - the ban
 * @returns the part of the ban's row
 */
export function EarlyBanEnd({ sanctionId }: { sanctionId: string }) {
  const { t } = useTranslation('moderation');
  const [isOpen, setIsOpen] = useState(false);
  const ban = useKeepBan(sanctionId);
  /** Saves the reason, then closes the form. */
  const keep = async (reason: string) => {
    await ban.keep(reason);
    setIsOpen(false);
  };
  return (
    <div className="flex flex-col gap-2">
      <p className="m-0 text-ink">{t('sanctions.early.note')}</p>
      {ban.failure !== null && <Notice tone="error">{t(`failures.${ban.failure}`)}</Notice>}
      {ban.isKept && <Notice tone="success">{t('sanctions.early.done')}</Notice>}
      {isOpen ? (
        <ReasonForm
          id={`keep-${sanctionId}`}
          label={t('sanctions.early.reason')}
          hint={t('sanctions.early.hint')}
          confirmLabel={t('sanctions.early.confirm')}
          isBusy={ban.isBusy}
          onConfirm={keep}
          onCancel={() => setIsOpen(false)}
        />
      ) : (
        <div>
          <Button variant="secondary" onClick={() => setIsOpen(true)}>
            {t('sanctions.early.open')}
          </Button>
        </div>
      )}
    </div>
  );
}
