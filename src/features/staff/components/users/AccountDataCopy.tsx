/**
 * AccountDataCopy: where a banned person's data copy stands, and sending a new link (S1-E13-10; Laura,
 * LEGAL, and Vera, PRIVACY, 23 Dec 2026).
 *
 * Who shows it: AccountPage, in the Data copy section. What it calls: send(note) from
 * useStaffAccountCopy(). Staff see dates, why the link waits and what was left out, never the link or the
 * file.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { LabelRows } from '@/components/ui/LabelRows';
import { Notice } from '@/components/ui/Notice';
import type { StaffAccountCopy } from '@/features/account-copy/api/staffAccountCopy';
import type { useStaffAccountCopy } from '@/features/account-copy/hooks/useStaffAccountCopy';
import { leftOutItemName } from '@/features/account-copy/lib/leftOutItemName';
import { ReasonForm } from '@/features/moderation/components/ReasonForm';
import { formatLocalDateTime } from '@/lib/local-time';

/** useStaffAccountCopy's result. */
type CopyState = ReturnType<typeof useStaffAccountCopy>;

/**
 * The link's three dates.
 *
 * @returns the label rows
 */
function CopyDates({ copy }: { copy: StaffAccountCopy }) {
  const { t, i18n } = useTranslation('staff');
  const when = (isoTime: string | null) =>
    isoTime === null
      ? t('users.dataCopy.never')
      : formatLocalDateTime(new Date(isoTime), i18n.language);
  return (
    <LabelRows
      rows={[
        { label: t('users.dataCopy.sentAt'), value: when(copy.sentAt) },
        { label: t('users.dataCopy.expiresAt'), value: when(copy.expiresAt) },
        { label: t('users.dataCopy.openedAt'), value: when(copy.openedAt) },
      ]}
    />
  );
}

/**
 * The items that are illegal to share, each with its case.
 *
 * @returns the list, or nothing when there are none or this role may not see them
 */
function CopyLeftOut({ copy }: { copy: StaffAccountCopy }) {
  const { t } = useTranslation('staff');
  if (copy.leftOut === null || copy.leftOut.length === 0) return null;
  return (
    <div className="flex flex-col gap-2">
      <h3 className="m-0 type-label font-semibold text-ink-heading">
        {t('users.dataCopy.leftOut')}
      </h3>
      <ul className="m-0 flex list-none flex-col gap-1 p-0 text-ink">
        {copy.leftOut.map((item, index) => (
          <li key={`${item.caseReference}-${index}`} className="break-words">
            {t('users.dataCopy.leftOutLine', {
              item: leftOutItemName(item, (kind, values) =>
                t(`users.dataCopy.items.${kind}`, values),
              ),
              reference: item.caseReference,
            })}
          </li>
        ))}
      </ul>
    </div>
  );
}

/**
 * The button, then the note it needs.
 *
 * @returns the button or the form
 */
function SendLink({ state }: { state: CopyState }) {
  const { t } = useTranslation('staff');
  const [isOpen, setIsOpen] = useState(false);
  if (!isOpen) {
    return (
      <Button variant="secondary" className="self-start" onClick={() => setIsOpen(true)}>
        {t('users.dataCopy.send')}
      </Button>
    );
  }
  return (
    <ReasonForm
      id="data-copy-note"
      label={t('users.dataCopy.sendNote')}
      confirmLabel={t('users.dataCopy.sendConfirm')}
      isBusy={state.isSending}
      onConfirm={async (note) => {
        await state.send(note);
        setIsOpen(false);
      }}
      onCancel={() => setIsOpen(false)}
    />
  );
}

/**
 * Renders the section's content.
 *
 * @param props.state - useStaffAccountCopy's result
 * @returns the dates, why the link waits, what was left out and the send form
 */
export function AccountDataCopy({ state }: { state: CopyState }) {
  const { t } = useTranslation('staff');
  const { copy } = state;
  if (copy === null) return <Notice tone="error">{t('users.dataCopy.loadFailed')}</Notice>;
  // One line says where a waiting link stands: just sent by this person, or queued before.
  const isWaiting = copy.isQueued || state.hasSent;
  return (
    <div className="flex flex-col gap-4">
      <p className="m-0 text-ink-muted">{t('users.dataCopy.intro')}</p>
      {copy.checks.map((check) => (
        <Notice key={check} tone="info">
          {t(`users.dataCopy.checks.${check}`)}
        </Notice>
      ))}
      <CopyDates copy={copy} />
      <CopyLeftOut copy={copy} />
      <div role="status">
        {isWaiting && (
          <Notice tone="success">
            {t(state.hasSent ? 'users.dataCopy.sent' : 'users.dataCopy.queued')}
          </Notice>
        )}
      </div>
      {state.sendFailure !== null && (
        <Notice tone="error">{t(`users.dataCopy.failures.${state.sendFailure}`)}</Notice>
      )}
      {copy.maySend && !isWaiting && <SendLink state={state} />}
    </div>
  );
}
