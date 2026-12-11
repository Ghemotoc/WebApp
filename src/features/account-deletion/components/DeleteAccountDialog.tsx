/**
 * DeleteAccountDialog: "Delete the account?" over Settings › Delete account (story S1-E13-03;
 * board J17-DeleteConfirm, NEWLOOK-12b; it replaces the second panel of board Settings 6.3).
 *
 * Top to bottom as on the board: the title with a corner ×, when the account is deleted for good
 * and that logging in before then cancels it, that forum posts stay under "Deleted user", then
 * "Type <username> to confirm" with its field, "Delete in 14 days" and "Keep the account". While
 * the last log-in is too old, "Log in again to confirm" (ConfirmLogIn) stands in place of the
 * field and the delete button, so nobody can delete an account on a device left signed in.
 * Pressing delete before the username is typed says what is missing beside the field and deletes
 * nothing (useMissingField; the bundle's done-when line).
 * Board J17 also draws "Delete now"; it comes with its own pull request (Delete now, J18c), so
 * the line about it is left out here (docs/board-fixes.md).
 * It is a native <dialog> opened with showModal(), so the focus stays inside and Escape keeps the
 * account; the focus starts on "Keep the account", the safe choice.
 * Who shows it: DeleteAccountSection. What it calls: useRequestAccountDeletion, useMyNames
 * (features/account) and ConfirmLogIn; after a request the whole app reads its state again and
 * AccountClosingGate shows the closing page.
 */
import { useEffect, useRef, useState, type FormEvent } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { DialogCloseButton } from '@/components/ui/DialogCloseButton';
import { Notice } from '@/components/ui/Notice';
import { TextInput } from '@/components/ui/TextInput';
import { useMyNames } from '@/features/account/hooks/useMyNames';
import { formatLocalDate } from '@/lib/local-time';
import { useMissingField } from '@/lib/forms/useMissingField';

import { useRequestAccountDeletion } from '../hooks/useAccountDeletion';
import { useAccountDeletionTranslation } from '../registerAccountDeletionTranslations';

import { ConfirmLogIn } from './ConfirmLogIn';

/** The id of the username field, so the focus can move there when it is missing. */
const usernameFieldId = 'delete-account-username';

/** What the dialog needs. */
export interface DeleteAccountDialogProps {
  isOpen: boolean;
  /** Days until the account is deleted for good (account_deletion_days). */
  deletionDays: number;
  /** True when the last log-in is recent enough to confirm. */
  signedInRecently: boolean;
  /** "Keep the account", the × and Escape: closes the dialog. */
  onClose: () => void;
}

/**
 * The message after a refused or failed request, as a key under confirm.failures.
 *
 * @param mutation - useRequestAccountDeletion's result
 * @param mustLogInAgain - true while the ways to log in again show
 * @returns the key, or null when there is nothing to say
 */
function requestFailureKey(
  mutation: ReturnType<typeof useRequestAccountDeletion>,
  mustLogInAgain: boolean,
): string | null {
  if (mutation.isError) return 'deleteFailed';
  // "Log in again" is said only until the person has done it.
  if (mutation.data?.outcome === 'sign_in_again') return mustLogInAgain ? 'signInAgain' : null;
  if (mutation.data?.outcome === 'staff_account') return 'staffAccount';
  return null;
}

/**
 * Opens and closes the native dialog as isOpen changes, starting on the safe choice.
 *
 * @param isOpen - whether the dialog should be open
 * @returns the ref for the <dialog>
 */
function useModalDialog(isOpen: boolean) {
  const dialogRef = useRef<HTMLDialogElement>(null);
  useEffect(() => {
    const dialog = dialogRef.current;
    if (dialog === null) return;
    if (isOpen && !dialog.open) {
      // showModal() keeps the focus inside; the main button comes first (design books item 8),
      // so the focus is put on "Keep the account" by hand.
      dialog.showModal();
      dialog.querySelector<HTMLElement>('[data-safe-choice]')?.focus();
    }
    if (!isOpen && dialog.open) dialog.close();
  }, [isOpen]);
  return dialogRef;
}

/** What the typed-username form needs. */
interface UsernameFormProps {
  /** The account's username, which the person types to confirm. */
  handle: string;
  deletionDays: number;
  isDeleting: boolean;
  onDelete: () => void;
}

/**
 * "Type <username> to confirm" and "Delete in 14 days": the delete goes ahead only once the
 * field holds the username exactly; otherwise the field says what is missing.
 *
 * @returns the form
 */
function UsernameForm({ handle, deletionDays, isDeleting, onDelete }: UsernameFormProps) {
  const { t } = useAccountDeletionTranslation();
  const [typed, setTyped] = useState('');
  // Step 1: anything but the username itself counts as missing (spaces around it are forgiven).
  const typedHandle = typed.trim();
  const missing = useMissingField(typedHandle !== handle, usernameFieldId);
  const messageKey = typedHandle === '' ? 'confirm.typeMissing' : 'confirm.typeWrong';

  /** Step 2: on press, either say what is missing or ask for the deletion. */
  function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (!missing.isReadyToSend()) return;
    onDelete();
  }

  return (
    <form className="flex flex-col gap-4" onSubmit={submit} noValidate>
      <TextInput
        id={usernameFieldId}
        label={t('confirm.typeLabel', { handle })}
        autoComplete="off"
        spellCheck={false}
        value={typed}
        onChange={(event) => setTyped(event.target.value)}
        errorMessage={missing.isShown ? t(messageKey, { handle }) : undefined}
      />
      <Button type="submit" variant="destructive" className="w-fit" disabled={isDeleting}>
        <ActionIcon name="bin" size={20} />
        {t('confirm.delete', { count: deletionDays })}
      </Button>
    </form>
  );
}

/** What the step between the words and "Keep the account" needs. */
interface ConfirmStepProps {
  deletionDays: number;
  signedInRecently: boolean;
}

/**
 * The step itself: "Log in again to confirm" while the last log-in is old, otherwise the
 * typed-username form, then any refusal or failure in plain words.
 *
 * @returns the step
 */
function ConfirmStep({ deletionDays, signedInRecently }: ConfirmStepProps) {
  const { t } = useAccountDeletionTranslation();
  const request = useRequestAccountDeletion();
  const { names } = useMyNames();
  // A refusal for an old log-in reads the state again (the hook does), which brings the ways to
  // log in back; its message stays only until the person has logged in again.
  const mustLogInAgain = !signedInRecently;
  // Remembered from the first draw, so "Logged in again." shows once the person has done it.
  const [neededLogIn] = useState(mustLogInAgain);
  const failureKey = requestFailureKey(request, mustLogInAgain);
  const handle = names?.handle ?? null;
  return (
    <>
      {mustLogInAgain && <ConfirmLogIn />}
      {neededLogIn && !mustLogInAgain && <Notice tone="success">{t('confirm.confirmed')}</Notice>}
      {!mustLogInAgain && handle !== null && (
        <UsernameForm
          handle={handle}
          deletionDays={deletionDays}
          isDeleting={request.isPending}
          onDelete={() => request.mutate()}
        />
      )}
      {failureKey !== null && <Notice tone="error">{t(`confirm.failures.${failureKey}`)}</Notice>}
    </>
  );
}

/**
 * Renders the dialog.
 *
 * @returns the native <dialog> with role alertdialog
 */
export function DeleteAccountDialog({
  isOpen,
  deletionDays,
  signedInRecently,
  onClose,
}: DeleteAccountDialogProps) {
  const { t, i18n } = useAccountDeletionTranslation();
  const dialogRef = useModalDialog(isOpen);
  // The time the dialog was drawn, read once, so the date doesn't move while it is on screen.
  const [openedAt] = useState(() => Date.now());
  const deletedOn = new Date(openedAt + deletionDays * 24 * 60 * 60 * 1000);
  return (
    <dialog
      ref={dialogRef}
      role="alertdialog"
      aria-labelledby="delete-account-dialog-heading"
      aria-describedby="delete-account-dialog-body"
      onClose={onClose}
      className="m-auto max-h-[calc(100dvh-32px)] w-[min(560px,calc(100vw-32px))] overflow-y-auto rounded-dialog border border-border bg-surface p-6 text-ink shadow-dialog backdrop:bg-ink/45"
    >
      <div className="flex flex-col gap-4">
        <div className="flex items-start justify-between gap-3">
          <h2 id="delete-account-dialog-heading" className="m-0 type-heading">
            {t('confirm.heading')}
          </h2>
          <DialogCloseButton label={t('confirm.close')} onClose={onClose} />
        </div>
        <p id="delete-account-dialog-body" className="m-0 type-body text-ink">
          {t('confirm.body', { date: formatLocalDate(deletedOn, i18n.language) })}
        </p>
        <p className="m-0 type-meta text-ink-muted">{t('confirm.forumPosts')}</p>
        <ConfirmStep deletionDays={deletionDays} signedInRecently={signedInRecently} />
        <ButtonRow>
          <Button variant="secondary" onClick={onClose} data-safe-choice>
            {t('confirm.keep')}
          </Button>
        </ButtonRow>
      </div>
    </dialog>
  );
}
