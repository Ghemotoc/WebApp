/**
 * DeleteChatDialog: the "Delete the chat with bookfox?" confirmation (story S1-E9-04; board
 * E13-Chat, redrawn for the Inbox as board E16-InboxDeleteChat, NEWLOOK-9a).
 *
 * An alertdialog with a corner ×, the line saying what happens (the chat leaves the reader's
 * Inbox now; the other person keeps a copy until they delete it too, then the messages are gone
 * for good), then "Delete chat" in the danger colour and "Keep the chat". It is a native <dialog>
 * opened with showModal(), so focus moves inside and Escape keeps the chat; focus starts on "Keep
 * the chat", the safe choice, because the main button comes first (design books item 8).
 * Who shows it: DeleteChatControl and InboxChatMoreMenu. What it calls: nothing; the caller
 * deletes.
 */
import { useEffect, useRef } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { DialogCloseButton } from '@/components/ui/DialogCloseButton';
import { Notice } from '@/components/ui/Notice';

import { useMessagesTranslation } from '../registerMessagesTranslations';

/** What the confirmation needs. */
export interface DeleteChatDialogProps {
  isOpen: boolean;
  /** The other person's name, said in the line under the title. */
  name: string;
  hasFailed: boolean;
  isDeleting: boolean;
  onClose: () => void;
  onConfirm: () => void;
}

/**
 * The confirmation popup (CALM-9, board E13; board E16 in the Inbox).
 *
 * @param props - whether it is open, the name, the deleting state and the two actions
 * @returns the native <dialog> with role alertdialog
 */
export function DeleteChatDialog(props: DeleteChatDialogProps) {
  const { t } = useMessagesTranslation();
  const dialogRef = useRef<HTMLDialogElement>(null);

  // Open and close the native dialog as the prop changes; showModal() traps focus inside.
  useEffect(() => {
    const dialog = dialogRef.current;
    if (dialog === null) return;
    if (props.isOpen && !dialog.open) {
      dialog.showModal();
      // The main button now comes first (design books item 8), so the focus is put on the
      // safe choice by hand instead of on the first button.
      dialog.querySelector<HTMLElement>('[data-safe-choice]')?.focus();
    }
    if (!props.isOpen && dialog.open) dialog.close();
  }, [props.isOpen]);

  return (
    <dialog
      ref={dialogRef}
      role="alertdialog"
      aria-labelledby="delete-chat-heading"
      aria-describedby="delete-chat-body"
      onClose={props.onClose}
      className="m-auto w-[min(480px,calc(100vw-32px))] rounded-card border border-border bg-surface p-6 text-ink shadow-card backdrop:bg-ink/45"
    >
      <div className="flex flex-col gap-4">
        <div className="flex items-start justify-between gap-3">
          <h2 id="delete-chat-heading" className="m-0 type-subheading">
            {t('deleteChat.title', { name: props.name })}
          </h2>
          <DialogCloseButton label={t('deleteChat.close')} onClose={props.onClose} />
        </div>
        <p id="delete-chat-body" className="m-0 type-body leading-relaxed text-ink-muted">
          {t('deleteChat.body', { name: props.name })}
        </p>
        {/* A failed attempt keeps the popup open with a plain message. */}
        {props.hasFailed && <Notice tone="error">{t('deleteChat.failed')}</Notice>}
        <ButtonRow className="mt-2">
          <Button variant="destructive" disabled={props.isDeleting} onClick={props.onConfirm}>
            <ActionIcon name="bin" size={16} />
            {t(props.isDeleting ? 'deleteChat.deleting' : 'deleteChat.confirm')}
          </Button>
          <Button variant="secondary" onClick={props.onClose} data-safe-choice>
            {t('deleteChat.cancel')}
          </Button>
        </ButtonRow>
      </div>
    </dialog>
  );
}
