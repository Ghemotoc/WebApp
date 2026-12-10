/**
 * InboxChatMoreMenu: More in a chat's header in the Inbox, holding Delete chat (NEWLOOK-9a; board
 * E16-InboxDeleteChat, approved by Robert, 10 Dec 2026, 22:07 UTC). It sits after Profile, Report
 * and Block on every chat that has started and isn't a request waiting for the reader.
 *
 * Delete chat opens the confirmation (DeleteChatDialog): the chat leaves the reader's Inbox at
 * once and the other person isn't told; once both have deleted it, the nightly clean-up deletes
 * the messages for good (purge_deleted_chats(), S1-E9-04). After deleting, the reader is back on
 * the Inbox with nothing open.
 * Who shows it: InboxChatPanel's header. What it calls: MoreMenu, DeleteChatDialog and
 * useDeleteChat → delete_conversation().
 */
import { useState } from 'react';
import { useNavigate } from 'react-router';

import { MoreMenu } from '@/components/ui/MoreMenu';
import { DeleteChatDialog } from '@/features/messages/components/DeleteChatDialog';
import { useDeleteChat } from '@/features/messages/hooks/useMessageSettings';
import { useMessagesTranslation } from '@/features/messages/registerMessagesTranslations';

import { useInboxTranslation } from '../registerInboxTranslations';

/** What the menu needs. */
export interface InboxChatMoreMenuProps {
  /** The other person's username. */
  handle: string;
  /** Their name as the chat shows it, said in the confirmation. */
  name: string;
  /** Where the reader goes once the chat is deleted: the Inbox with nothing open. */
  afterDeleteTo: string;
}

/**
 * Renders More and the confirmation it opens.
 *
 * @returns the menu button and the dialog
 */
export function InboxChatMoreMenu({ handle, name, afterDeleteTo }: InboxChatMoreMenuProps) {
  const { t } = useInboxTranslation();
  const messages = useMessagesTranslation();
  const [isConfirmOpen, setIsConfirmOpen] = useState(false);
  const deleting = useDeleteChat();
  const navigate = useNavigate();

  /** Closing forgets a failed attempt, so the next opening starts clean. */
  function close() {
    deleting.reset();
    setIsConfirmOpen(false);
  }

  /** Deletes, then goes back to the Inbox; a failure keeps the dialog open with its message. */
  async function confirm() {
    const isDeleted = await deleting.remove(handle).then(
      () => true,
      () => false,
    );
    if (!isDeleted) return;
    close();
    await navigate(afterDeleteTo);
  }

  return (
    <>
      <MoreMenu
        label={t('panel.moreFor', { name })}
        items={[
          {
            key: 'delete',
            label: messages.t('deleteChat.button'),
            isDanger: true,
            onSelect: () => setIsConfirmOpen(true),
          },
        ]}
      />
      <DeleteChatDialog
        isOpen={isConfirmOpen}
        name={name}
        hasFailed={deleting.hasFailed}
        isDeleting={deleting.isDeleting}
        onClose={close}
        onConfirm={() => void confirm()}
      />
    </>
  );
}
