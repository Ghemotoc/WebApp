/**
 * DeleteConfirmStep: the step of the delete dialog that deletes (stories S1-E13-03 and S1-E13-16).
 *
 * While the last log-in is too old, "Log in again to confirm" (ConfirmLogIn) stands in place of the
 * username and the buttons, so nobody can delete an account on a device left signed in; the database
 * checks it again. Then the typed username with its buttons, and any refusal in plain words.
 * Who shows it: DeleteAccountDialog. What it calls: useRequestAccountDeletion (14 days),
 * useDeleteAccountNow (at once), useMyNames (features/account).
 */
import { useState } from 'react';

import { Notice } from '@/components/ui/Notice';
import { useMyNames } from '@/features/account/hooks/useMyNames';

import { useRequestAccountDeletion } from '../hooks/useAccountDeletion';
import { useDeleteAccountNow } from '../hooks/useDeleteAccountNow';
import { useAccountDeletionTranslation } from '../registerAccountDeletionTranslations';

import { ConfirmLogIn } from './ConfirmLogIn';
import { DeleteUsernameForm } from './DeleteUsernameForm';

/** Each refusal's message, as a key under confirm.failures. */
const failureKeys = {
  sign_in_again: 'signInAgain',
  staff_account: 'staffAccount',
  signed_out: 'signedOut',
  switched_off: 'nowIsOff',
  // The answer never came, so the account may be deleted: the message doesn't say it failed.
  unavailable: 'noAnswer',
} as const;

/**
 * The message for the last answer.
 *
 * @param outcome - the last deletion's outcome, if any
 * @param mustLogInAgain - true while the ways to log in again show
 * @returns the key under confirm.failures, or null when there is nothing to say
 */
function failureKeyOf(outcome: string | undefined, mustLogInAgain: boolean): string | null {
  // "Log in again" is said only until the person has done it.
  if (outcome === 'sign_in_again' && !mustLogInAgain) return null;
  return failureKeys[outcome as keyof typeof failureKeys] ?? null;
}

/** What the step needs. */
export interface DeleteConfirmStepProps {
  deletionDays: number;
  /** True when the last log-in is recent enough to confirm. */
  signedInRecently: boolean;
  /** True while the switch delete_now is on. */
  canDeleteNow: boolean;
  /** True for a closing account, which is offered only Delete now. */
  isClosing: boolean;
}

/**
 * The two deletions the step can ask for, and what the last one answered.
 *
 * @param mustLogInAgain - true while the ways to log in again show
 * @returns the two actions, whether one is on its way and the message's key, if any
 */
function useTwoDeletions(mustLogInAgain: boolean) {
  const later = useRequestAccountDeletion();
  const now = useDeleteAccountNow();
  const hasFailed = later.isError || now.isError;
  const lastOutcome = now.data?.outcome ?? later.data?.outcome;
  return {
    /** Asks for the 14 days, forgetting an earlier answer about Delete now. */
    deleteLater: () => {
      now.reset();
      later.mutate();
    },
    deleteNow: (handle: string) => now.mutate(handle),
    isDeleting: later.isPending || now.isPending,
    failureKey: hasFailed ? 'deleteFailed' : failureKeyOf(lastOutcome, mustLogInAgain),
  };
}

/**
 * Renders the step.
 *
 * @returns the ways to log in again, or the username and the buttons
 */
export function DeleteConfirmStep({
  deletionDays,
  signedInRecently,
  canDeleteNow,
  isClosing,
}: DeleteConfirmStepProps) {
  const { t } = useAccountDeletionTranslation();
  const mustLogInAgain = !signedInRecently;
  const deletions = useTwoDeletions(mustLogInAgain);
  const { names } = useMyNames();
  const { failureKey } = deletions;
  // Remembered from the first draw, so "Logged in again." shows once the person has done it.
  const [neededLogIn] = useState(mustLogInAgain);
  const failure = failureKey !== null && (
    <Notice tone="error">{t(`confirm.failures.${failureKey}`)}</Notice>
  );
  // Step 1: an old log-in: only the ways to log in again.
  if (mustLogInAgain) {
    return (
      <>
        <ConfirmLogIn />
        {failure}
      </>
    );
  }
  // Step 2: a fresh one: the username and the buttons.
  return (
    <>
      {neededLogIn && <Notice tone="success">{t('confirm.confirmed')}</Notice>}
      {names !== null && names.handle !== null && (
        <DeleteUsernameForm
          handle={names.handle}
          deletionDays={deletionDays}
          isDeleting={deletions.isDeleting}
          onDeleteLater={isClosing ? null : deletions.deleteLater}
          onDeleteNow={canDeleteNow ? deletions.deleteNow : null}
        />
      )}
      {failure}
    </>
  );
}
