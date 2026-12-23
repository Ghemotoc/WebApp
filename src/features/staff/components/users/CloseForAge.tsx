/**
 * CloseForAge: "Close because of age" on the account page (story S1-E2-32; Laura, LEGAL, 23 Dec 2026;
 * Terms 1.1, sections 2 and 15).
 *
 * Who shows it: AccountActions, on the account page only. What it calls: useAgeClosing for the reasons
 * that fit now, and act() with the choice; the database checks everything again. It shows nothing for a
 * staff account, a closed account, or while the rules for closed accounts are off.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';

import type { AccountSummary } from '../../api/userManagement';
import type { useAccountActions } from '../../hooks/useAccountActions';
import { useAgeClosing } from '../../hooks/useAgeDecisions';

import { CloseForAgeForm } from './CloseForAgeForm';

/**
 * Renders the button and, once pressed, the form.
 *
 * @param props.summary - the account
 * @param props.actions - useAccountActions's result
 * @returns the button and form, an error, or null
 */
export function CloseForAge({
  summary,
  actions,
}: {
  summary: AccountSummary;
  actions: Pick<ReturnType<typeof useAccountActions>, 'act' | 'isBusy'>;
}) {
  const { t } = useTranslation('staff');
  const [isOpen, setIsOpen] = useState(false);
  const isClosed = summary.status === 'banned' || summary.status === 'deleted';
  const isOffered = summary.staffRoles.length === 0 && !isClosed;
  const { choices, loadFailed } = useAgeClosing(summary.userId, isOffered);
  if (!isOffered) return null;
  if (loadFailed) return <Notice tone="error">{t('users.ageClosing.loadFailed')}</Notice>;
  if (choices === null) return null;
  return (
    <div className="flex flex-col gap-4">
      <div>
        <Button variant="destructive" aria-expanded={isOpen} onClick={() => setIsOpen(!isOpen)}>
          {t('users.ageClosing.open')}
        </Button>
      </div>
      {isOpen && (
        <CloseForAgeForm
          choices={choices}
          isBusy={actions.isBusy}
          onClose={async (closing) => {
            await actions.act(closing);
            setIsOpen(false);
          }}
          onCancel={() => setIsOpen(false)}
        />
      )}
    </div>
  );
}
