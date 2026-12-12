/**
 * DeleteAccountSection: "Delete account" in Settings › Account (story S1-E13-03; board
 * J16-SettingsDelete, NEWLOOK-12b; GDPR art. 17; Apple guideline 5.1.1(v)).
 *
 * Top to bottom as on the board: the heading and its line (the account closes at once and is
 * deleted for good 14 days later; logging in before then cancels it), then three rows with a
 * hairline above each: "Download stories first" (DownloadStoriesFirst, only for a writer with
 * stories), "Delete the account" with "Delete account", which opens the dialog
 * (DeleteAccountDialog, board J17), and "What stays". The section has id "delete-account", so
 * /delete-account opens it; a provider's return after "Log in again" adds ?delete=confirm, which
 * opens the dialog straight away (socialReturn.ts).
 * Who shows it: SettingsGroupPanel. What it calls: useMyAccountDeletion, SettingsBox, SettingsRow.
 */
import { useState } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import { SettingsBox } from '@/components/ui/SettingsBox';
import { DownloadStoriesFirst } from '@/features/data-export/components/DownloadStoriesFirst';
import { SettingsRow } from '@/features/writing/components/SettingsRow';

import { useMyAccountDeletion } from '../hooks/useAccountDeletion';
import { useAccountDeletionTranslation } from '../registerAccountDeletionTranslations';

import { DeleteAccountDialog } from './DeleteAccountDialog';

/** The search part a provider's return carries when the person was confirming a deletion. */
export const confirmDeleteSearch = 'delete=confirm';

/**
 * Says whether the page was opened by a provider's return from "Log in again", and takes the
 * mark off the address so a reload doesn't open the dialog again.
 *
 * @returns true when the dialog should open straight away
 */
function cameBackToConfirm(): boolean {
  const params = new URLSearchParams(window.location.search);
  if (params.get('delete') !== 'confirm') return false;
  params.delete('delete');
  const search = params.toString();
  const address = `${window.location.pathname}${search === '' ? '' : `?${search}`}${window.location.hash}`;
  window.history.replaceState(window.history.state, '', address);
  return true;
}

/** What the rows need. */
interface SectionRowsProps {
  /** "Delete account": opens the dialog. */
  onDelete: () => void;
}

/** The three rows, once the account's state is known and it is open. */
function SectionRows({ onDelete }: SectionRowsProps) {
  const { t } = useAccountDeletionTranslation();
  const deletion = useMyAccountDeletion();
  if (deletion.isError) return <Notice tone="error">{t('settings.loadFailed')}</Notice>;
  // A closing account sees the closing page instead of Settings (AccountClosingGate).
  if (deletion.data === undefined || deletion.data.state !== 'open') return null;
  return (
    <>
      <DownloadStoriesFirst />
      <SettingsRow
        id="delete-the-account"
        label={t('settings.deleteLabel')}
        hint={t('settings.deleteHint')}
      >
        <Button variant="destructive" onClick={onDelete}>
          <ActionIcon name="bin" size={20} />
          {t('settings.start')}
        </Button>
      </SettingsRow>
      <SettingsRow id="what-stays" label={t('settings.staysLabel')} hint={t('settings.staysHint')}>
        {null}
      </SettingsRow>
    </>
  );
}

/**
 * Renders the section and, once "Delete account" is pressed, the dialog.
 *
 * @returns the section
 */
export function DeleteAccountSection() {
  const { t } = useAccountDeletionTranslation();
  const deletion = useMyAccountDeletion();
  const [isDialogOpen, setIsDialogOpen] = useState(cameBackToConfirm);
  const openState = deletion.data?.state === 'open' ? deletion.data : null;
  return (
    <>
      <SettingsBox
        id="delete-account"
        heading={t('settings.heading')}
        hint={t('settings.intro', { count: openState?.deletionDays ?? 14 })}
      >
        <SectionRows onDelete={() => setIsDialogOpen(true)} />
      </SettingsBox>
      {/* Drawn only while open, so its date and typed name start afresh each time; it sits
          outside the box so the box's row lines don't reach it. */}
      {isDialogOpen && openState !== null && (
        <DeleteAccountDialog
          isOpen
          deletionDays={openState.deletionDays}
          signedInRecently={openState.signedInRecently}
          onClose={() => setIsDialogOpen(false)}
        />
      )}
    </>
  );
}
