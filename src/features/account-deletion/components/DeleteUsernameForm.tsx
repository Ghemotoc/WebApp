/**
 * DeleteUsernameForm: "Type <username> to confirm" and the delete buttons under it (stories
 * S1-E13-03 and S1-E13-16; boards J17-DeleteConfirm and J18-AccountClosing).
 *
 * "Delete in 14 days" comes first and is what Enter does, because it can be undone; "Delete now"
 * stands beside it while the switch delete_now is on. A closing account waits already, so it is
 * offered only Delete now. Both stay pressable: pressed before the username is typed, they say what
 * is missing beside the field and delete nothing (useMissingField).
 * Who shows it: DeleteAccountDialog. What it calls: useMissingField.
 */
import { useState, type FormEvent } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { TextInput } from '@/components/ui/TextInput';
import { useMissingField } from '@/lib/forms/useMissingField';

import { useAccountDeletionTranslation } from '../registerAccountDeletionTranslations';

/** The id of the username field, so the focus can move there when it is missing. */
const usernameFieldId = 'delete-account-username';

/** What the form needs. */
export interface DeleteUsernameFormProps {
  /** The account's username, which the person types to confirm. */
  handle: string;
  deletionDays: number;
  /** True while either deletion is on its way. */
  isDeleting: boolean;
  /** "Delete in 14 days"; null for an account that is closing already. */
  onDeleteLater: (() => void) | null;
  /** "Delete now", with the username; null while the switch is off. */
  onDeleteNow: ((handle: string) => void) | null;
}

/**
 * Renders the form.
 *
 * @returns the field and one or two delete buttons
 */
export function DeleteUsernameForm({
  handle,
  deletionDays,
  isDeleting,
  onDeleteLater,
  onDeleteNow,
}: DeleteUsernameFormProps) {
  const { t } = useAccountDeletionTranslation();
  const [typed, setTyped] = useState('');
  // Step 1: anything but the username itself counts as missing (spaces around it are forgiven).
  const typedHandle = typed.trim();
  const missing = useMissingField(typedHandle !== handle, usernameFieldId);
  const messageKey = typedHandle === '' ? 'confirm.typeMissing' : 'confirm.typeWrong';

  /** Step 2: on press, either say what is missing or go ahead with that button's deletion. */
  function press(deletion: ((handle: string) => void) | null) {
    if (missing.isReadyToSend()) deletion?.(handle);
  }

  /** Enter in the field does what the first button does. */
  function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    press(onDeleteLater ?? onDeleteNow);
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
      <ButtonRow>
        {onDeleteLater !== null && (
          <Button type="submit" variant="destructive" disabled={isDeleting}>
            <ActionIcon name="bin" size={20} />
            {t('confirm.delete', { count: deletionDays })}
          </Button>
        )}
        {onDeleteNow !== null && (
          <Button variant="destructive" disabled={isDeleting} onClick={() => press(onDeleteNow)}>
            <ActionIcon name="bin" size={20} />
            {t('confirm.deleteNow')}
          </Button>
        )}
      </ButtonRow>
    </form>
  );
}
