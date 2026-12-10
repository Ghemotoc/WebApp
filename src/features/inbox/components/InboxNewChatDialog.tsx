/**
 * InboxNewChatDialog: New chat in the Inbox (NEWLOOK-9a; board E14-InboxNewChat, approved by
 * Robert, 10 Dec 2026, 22:07 UTC). New chat beside the Inbox title opens it
 * (/inbox?dialog=new-chat), so the Back button closes it too.
 *
 * As the board draws it: "New chat" with a corner ×, To with the people found (InboxNewChatPeople),
 * then, once someone is picked, "Message to mara.writes" and the buttons Send (the one main
 * button, with the send icon) and Cancel. Send opens the chat in the Inbox; someone who doesn't
 * follow the reader back gets it as a message request (board E11). Escape, the × and Cancel close
 * it. A story link being sent from a share dialog starts in the message box. Send stays pressable and says what is missing beside the field (design books item 9).
 * Who shows it: InboxPage, while the address says so. What it calls: InboxNewChatPeople,
 * useStartChat and the router.
 */
import { useEffect, useRef, useState, type FormEvent } from 'react';
import { useNavigate } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { DialogCloseButton } from '@/components/ui/DialogCloseButton';
import { Notice } from '@/components/ui/Notice';
import { Textarea } from '@/components/ui/Textarea';
import type { NewChatPerson } from '@/features/messages/api/messages';
import { useSharedLink } from '@/features/messages/hooks/useSharedLink';
import { useMessagesTranslation } from '@/features/messages/registerMessagesTranslations';
import { useMissingField } from '@/lib/forms/useMissingField';

import { useStartChat } from '../hooks/useStartChat';
import { inboxHref } from '../lib/inboxItems';
import { useInboxTranslation } from '../registerInboxTranslations';

import { InboxNewChatPeople } from './InboxNewChatPeople';

/** The longest message the database takes (send_message(), S1-E9-01). */
const messageLimit = 2000;

/**
 * The form inside the dialog: who, the message, and the buttons.
 *
 * @param props.onClose - closes the dialog without sending
 * @returns the form
 */
function NewChatForm({ onClose }: { onClose: () => void }) {
  const { t } = useInboxTranslation();
  const messages = useMessagesTranslation();
  const navigate = useNavigate();
  const starting = useStartChat();
  const [person, setPerson] = useState<NewChatPerson | null>(null);
  // A story link being sent (GAPS-7a) starts in the message box; sending opens the chat without it.
  const shared = useSharedLink();
  const [body, setBody] = useState(shared.link ?? '');
  // Design books item 9: Send says what is missing, the person first, then the words.
  const whoMissing = useMissingField(person === null, 'new-chat-first-person');
  const bodyMissing = useMissingField(body.trim() === '', 'new-chat-message');

  /** Sends the first message, then opens the chat in the Inbox. */
  async function handleSubmit(event: FormEvent) {
    event.preventDefault();
    if (!whoMissing.isReadyToSend() || person === null) return;
    if (!bodyMissing.isReadyToSend()) return;
    const isSent = await starting.send({ handle: person.handle, body: body.trim() }).then(
      () => true,
      () => false,
    );
    if (isSent) await navigate(inboxHref({ filter: 'messages', chat: person.handle }));
  }

  return (
    <form noValidate onSubmit={(event) => void handleSubmit(event)} className="flex flex-col gap-4">
      <InboxNewChatPeople
        chosenHandle={person?.handle ?? null}
        onChoose={setPerson}
        missingMessage={whoMissing.isShown ? t('newChat.pickSomeone') : undefined}
      />
      {person !== null && (
        <Textarea
          id="new-chat-message"
          label={messages.t('chat.composerLabel', { name: person.displayName })}
          rows={4}
          maxLength={messageLimit}
          errorMessage={bodyMissing.isShown ? t('newChat.writeSomething') : undefined}
          value={body}
          onChange={(event) => setBody(event.target.value)}
        />
      )}
      <div aria-live="polite">
        {starting.failure !== null && (
          <Notice tone="error">
            {messages.t(`failures.${starting.failure}`, { minutes: starting.waitMinutes ?? 60 })}
          </Notice>
        )}
      </div>
      <ButtonRow>
        <Button type="submit" disabled={starting.isSending}>
          <ActionIcon name="send" size={16} />
          {messages.t('chat.send')}
        </Button>
        <Button type="button" variant="secondary" onClick={onClose}>
          {t('newChat.cancel')}
        </Button>
      </ButtonRow>
    </form>
  );
}

/**
 * Renders the dialog.
 *
 * @param props.isOpen - true while the address says the dialog is open
 * @param props.onClose - takes the dialog out of the address
 * @returns the native <dialog>
 */
export function InboxNewChatDialog({ isOpen, onClose }: { isOpen: boolean; onClose: () => void }) {
  const { t } = useInboxTranslation();
  const dialogRef = useRef<HTMLDialogElement>(null);
  // Open and close the native dialog as the address changes; showModal() keeps focus inside.
  useEffect(() => {
    const dialog = dialogRef.current;
    if (dialog === null) return;
    if (isOpen && !dialog.open) dialog.showModal();
    if (!isOpen && dialog.open) dialog.close();
  }, [isOpen]);
  return (
    <dialog
      ref={dialogRef}
      aria-labelledby="new-chat-heading"
      onClose={onClose}
      className="m-auto w-[min(560px,calc(100vw-32px))] rounded-dialog border border-border bg-page p-6 text-ink shadow-dialog backdrop:bg-ink/45"
    >
      {isOpen && (
        <div className="flex flex-col gap-4">
          <div className="flex items-start justify-between gap-3">
            <h2 id="new-chat-heading" className="m-0 type-heading">
              {t('newChat.title')}
            </h2>
            <DialogCloseButton label={t('newChat.close')} onClose={onClose} />
          </div>
          <NewChatForm onClose={onClose} />
        </div>
      )}
    </dialog>
  );
}
