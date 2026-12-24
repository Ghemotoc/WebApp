/**
 * DeleteAccountDialog: "Delete the account?" over Settings › Delete account and over the closing
 * page (stories S1-E13-03 and S1-E13-16; boards J17-DeleteConfirm and J18-AccountClosing).
 *
 * Top to bottom as on the board: the title with a corner ×, what happens in 14 days and what Delete
 * now does, a link to a copy of the data, what stays and what other people lose, then the step that
 * deletes (DeleteConfirmStep) and "Keep the account". A closing account is offered only Delete now.
 * While the switch delete_now is off, the dialog names only the 14 days.
 * It is a native <dialog> opened with showModal(), so the focus stays inside and Escape keeps the
 * account; the focus starts on "Keep the account", the safe choice.
 * Who shows it: DeleteAccountSection and ClosingAccountPage. What it calls: DeletionEffectsList and
 * DeleteConfirmStep; after a request for the 14 days the whole app reads its state again and
 * AccountClosingGate shows the closing page; after Delete now, Account deleted opens.
 */
import { useEffect, useRef, useState } from 'react';
import { Link } from 'react-router';

import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { DialogCloseButton } from '@/components/ui/DialogCloseButton';
import { formatLocalDate } from '@/lib/local-time';

import { useAccountDeletionTranslation } from '../registerAccountDeletionTranslations';

import { DeleteConfirmStep, type DeleteConfirmStepProps } from './DeleteConfirmStep';
import { DeletionEffectsList } from './DeletionEffectsList';

/** What the dialog needs. */
export interface DeleteAccountDialogProps extends DeleteConfirmStepProps {
  isOpen: boolean;
  /** "Keep the account" (or "Go back" for a closing account), the × and Escape: closes the dialog. */
  onClose: () => void;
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
      // so the focus is put on the safe choice by hand.
      dialog.showModal();
      dialog.querySelector<HTMLElement>('[data-safe-choice]')?.focus();
    }
    if (!isOpen && dialog.open) dialog.close();
  }, [isOpen]);
  return dialogRef;
}

/** What each choice does, one line for each choice on offer. */
function ChoiceLines({
  deletionDays,
  canDeleteNow,
  isClosing,
}: Pick<DeleteConfirmStepProps, 'deletionDays' | 'canDeleteNow' | 'isClosing'>) {
  const { t, i18n } = useAccountDeletionTranslation();
  // The time the dialog was drawn, read once, so the date doesn't move while it is on screen.
  const [openedAt] = useState(() => Date.now());
  const deletedOn = new Date(openedAt + deletionDays * 24 * 60 * 60 * 1000);
  const date = formatLocalDate(deletedOn, i18n.language);
  return (
    <div id="delete-account-dialog-body" className="flex flex-col gap-2">
      {!isClosing && (
        <p className="m-0 type-body text-ink">
          {canDeleteNow
            ? t('confirm.bodyLater', { count: deletionDays, date })
            : t('confirm.body', { date })}
        </p>
      )}
      {canDeleteNow && <p className="m-0 type-body text-ink">{t('confirm.bodyNow')}</p>}
    </div>
  );
}

/**
 * Renders the dialog.
 *
 * @returns the native <dialog> with role alertdialog
 */
export function DeleteAccountDialog({ isOpen, onClose, ...step }: DeleteAccountDialogProps) {
  const { t } = useAccountDeletionTranslation();
  const dialogRef = useModalDialog(isOpen);
  // The closing page has Download data on it; from Settings the link opens its own group.
  const downloadAddress = step.isClosing ? '#download-my-data' : '/settings#download-my-data';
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
        <ChoiceLines {...step} />
        {step.canDeleteNow && (
          <Link
            to={downloadAddress}
            onClick={onClose}
            className="w-fit type-body text-link underline"
          >
            {t('confirm.copyFirst')}
          </Link>
        )}
        <DeletionEffectsList canDeleteNow={step.canDeleteNow} />
        <DeleteConfirmStep {...step} />
        <ButtonRow>
          <Button variant="secondary" onClick={onClose} data-safe-choice>
            {t(step.isClosing ? 'confirm.goBack' : 'confirm.keep')}
          </Button>
        </ButtonRow>
      </div>
    </dialog>
  );
}
