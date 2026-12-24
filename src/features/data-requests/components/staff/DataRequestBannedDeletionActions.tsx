/**
 * DataRequestBannedDeletionActions: the buttons on a banned person's deletion, and the note each one
 * needs for the staff log (S1-E13-11).
 *
 * Who shows it: DataRequestBannedDeletion. What it calls: change() from useBannedDeletion(). The
 * database checks every step again.
 */
import { useState } from 'react';

import { Button } from '@/components/ui/Button';
import { ReasonForm } from '@/features/moderation/components/ReasonForm';
import { registerModerationTranslations } from '@/features/moderation/registerModerationTranslations';

import type { BannedDeletion, BannedDeletionChange } from '../../api/bannedDeletion';
import type { useBannedDeletion } from '../../hooks/useBannedDeletion';
import { useDataRequestsTranslation } from '../../registerDataRequestsTranslations';

/**
 * What staff can do now.
 *
 * @returns plan before it is planned; then stop, and hurry once the copy was opened; nothing after the
 * content is gone, while a case about a child is undecided, or for staff who may not act
 */
function changesFor(deletion: BannedDeletion): BannedDeletionChange[] {
  if (!deletion.mayAct || deletion.contentDeletedAt !== null) return [];
  if (!deletion.isPlanned) return deletion.checks.includes('case_open') ? [] : ['plan'];
  return deletion.copyOpenedAt === null ? ['stop'] : ['stop', 'hurry'];
}

/** What the buttons need. */
interface ActionsProps {
  deletion: BannedDeletion;
  state: ReturnType<typeof useBannedDeletion>;
}

/**
 * Renders the buttons, or the note of the one that was pressed.
 *
 * @returns the buttons or the form; nothing when there is nothing to do
 */
export function DataRequestBannedDeletionActions({ deletion, state }: ActionsProps) {
  const { t, i18n } = useDataRequestsTranslation();
  registerModerationTranslations(i18n);
  const [chosen, setChosen] = useState<BannedDeletionChange | null>(null);
  const changes = changesFor(deletion);
  if (changes.length === 0) return null;
  if (chosen === null || !changes.includes(chosen)) {
    return (
      <div className="flex flex-wrap gap-2">
        {changes.map((change) => (
          <Button key={change} variant="secondary" onClick={() => setChosen(change)}>
            {t(`deletion.actions.${change}`)}
          </Button>
        ))}
      </div>
    );
  }
  return (
    <ReasonForm
      key={chosen}
      id="data-request-deletion-note"
      label={t(`deletion.notes.${chosen}`)}
      confirmLabel={t(`deletion.confirm.${chosen}`)}
      isBusy={state.isChanging}
      onConfirm={async (note) => {
        await state.change(chosen, note);
        setChosen(null);
      }}
      onCancel={() => setChosen(null)}
    />
  );
}
