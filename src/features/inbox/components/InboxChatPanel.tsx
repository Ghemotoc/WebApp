/**
 * InboxChatPanel: one chat in the bordered panel beside the Inbox list (NEWLOOK-9a; boards E11
 * and E13, kit .ixp).
 *
 * As the boards draw it: the header on the box colour (the avatar, the name, the line about what
 * they write, then Profile, Report and Block as quiet buttons and More with Delete chat, board
 * E16), the messages, and at the bottom
 * the field with Send, the one raspberry button in the panel. When the rules stop the chat (board
 * E13: an adult who just turned 18 and a 16-year-old with messages from adults off), the field is
 * replaced by a line saying why on the box colour, with Change for the one who can change it, and
 * the chat stays readable. A request to the reader shows Accept request, No thanks and Delete
 * request there (S1-E9-01). Everything the bottom does is decided by the database through the
 * same conversation_with() that Messages reads (ChatBottom).
 * Who shows it: InboxPanel. What it calls: useConversation, ChatBottom, MessagesRegion,
 * ChatBlockDialog, ReportButton and InboxChatMoreMenu.
 */
import { useState } from 'react';
import { Link } from 'react-router';

import { Button } from '@/components/ui/Button';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { Notice } from '@/components/ui/Notice';
import { PersonAvatar } from '@/features/avatars/components/PersonAvatar';
import type { Conversation } from '@/features/messages/api/messages';
import { ChatBlockDialog } from '@/features/messages/components/ChatBlockDialog';
import { ChatBottom, MessagesRegion } from '@/features/messages/components/ChatPanel';
import { usePartnerLine } from '@/features/messages/hooks/usePartnerLine';
import { useConversation } from '@/features/messages/hooks/useMessages';
import { useMessagesTranslation } from '@/features/messages/registerMessagesTranslations';
import { ReportButton } from '@/features/reporting/components/ReportButton';
import { cn } from '@/lib/utils';

import { useInboxTranslation } from '../registerInboxTranslations';

import { InboxChatMoreMenu } from './InboxChatMoreMenu';

/**
 * The panel's header: who, what they write, and Profile, Report, Block and More.
 *
 * @param props.chat - the open chat
 * @param props.afterBlockTo - where the reader goes once blocked or once the chat is deleted
 * @returns the header
 */
function PanelHeader({ chat, afterBlockTo }: { chat: Conversation; afterBlockTo: string }) {
  const { t } = useInboxTranslation();
  const messages = useMessagesTranslation();
  const line = usePartnerLine(chat);
  const [isBlockOpen, setIsBlockOpen] = useState(false);
  return (
    <header className="flex min-h-20 flex-wrap items-center gap-3 bg-surface px-6 py-3">
      <PersonAvatar name={chat.displayName} handle={chat.handle} size="card" />
      <div className="flex min-w-0 flex-1 flex-col">
        <h2 id="inbox-panel-heading" className="m-0 truncate type-label text-ink-heading">
          {chat.displayName}
        </h2>
        {line.full !== null && <p className="m-0 type-meta">{line.full}</p>}
      </div>
      <Link to={`/u/${chat.handle}`} className={buttonClassName({ variant: 'secondary' })}>
        {t('panel.profile')}
      </Link>
      <ReportButton
        itemType="profile"
        itemReference={chat.handle}
        itemLabel={`@${chat.handle}`}
        look="quiet"
      />
      <Button
        variant="secondary"
        aria-haspopup="dialog"
        aria-label={messages.t('block.open', { name: chat.displayName })}
        onClick={() => setIsBlockOpen(true)}
      >
        {messages.t('block.button')}
      </Button>
      <ChatBlockDialog
        isOpen={isBlockOpen}
        onClose={() => setIsBlockOpen(false)}
        handle={chat.handle}
        name={chat.displayName}
        afterBlockTo={afterBlockTo}
      />
      {chat.status !== null && !chat.isRequestToMe && (
        <InboxChatMoreMenu
          handle={chat.handle}
          name={chat.displayName}
          afterDeleteTo={afterBlockTo}
        />
      )}
    </header>
  );
}

/**
 * The chat, once loaded.
 *
 * @returns the header, the messages and the bottom
 */
function LoadedPanel(props: {
  chat: Conversation;
  state: ReturnType<typeof useConversation>;
  afterBlockTo: string;
}) {
  const messages = useMessagesTranslation();
  const { chat } = props;
  // Board E13: a chat the reader can't write in ends on the box colour, with the line saying why.
  const isStopped = !chat.canSend && !chat.isRequestToMe;
  return (
    <>
      <title>{messages.t('chatDocumentTitle', { name: chat.displayName })}</title>
      <PanelHeader chat={chat} afterBlockTo={props.afterBlockTo} />
      <div className="flex flex-1 flex-col justify-end p-6">
        <MessagesRegion chat={chat} />
      </div>
      <div className={cn('border-t border-border px-6 py-4', isStopped && 'bg-surface')}>
        <ChatBottom chat={chat} state={props.state} composerLook="labelled" />
      </div>
    </>
  );
}

/**
 * Renders the chat with this person in the panel.
 *
 * @param props.handle - the other person's username from the address
 * @param props.afterBlockTo - where the reader goes once blocked (the Inbox, no chat open)
 * @returns the panel's insides: the chat, a notice or a plain line
 */
export function InboxChatPanel({ handle, afterBlockTo }: { handle: string; afterBlockTo: string }) {
  const messages = useMessagesTranslation();
  const state = useConversation(handle);
  if (state.chat.isError) {
    return (
      <div className="p-6">
        <Notice tone="error">{messages.t('chat.loadFailed')}</Notice>
      </div>
    );
  }
  if (state.chat.isPending) return null;
  if (state.chat.data === null) {
    return <p className="m-0 p-6 text-ink-muted">{messages.t('chat.notFound')}</p>;
  }
  return <LoadedPanel chat={state.chat.data} state={state} afterBlockTo={afterBlockTo} />;
}
