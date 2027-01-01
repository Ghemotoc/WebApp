/**
 * InboxPage: /inbox, one place for messages, notes and message requests (bundle NEWLOOK-9a;
 * boards E11-Inbox, E11-Inbox-Night, E12-InboxNote and E13-InboxChat of the new look).
 *
 * As the boards draw it: the list in a 460 px column (the 48 px title, then the four filter
 * buttons Everything, Messages, Notes and Requests with their numbers, then the rows), and the
 * open item in the bordered panel beside it, 24 px apart. Messages pressed puts the rules in words
 * above the list (E13); Notes pressed puts "Mark everything as read" beside the title (E12). The
 * address carries the filter and what is open (/inbox?show=messages&chat=bookfox), so links and
 * the Back button work. No adverts anywhere in the Inbox. It reads today's notifications,
 * messages and message requests; nothing new is stored.
 * Below 1024 px one thing at a time: the list, or the open item under a Back link (rule 21).
 * New chat (board E14, ?dialog=new-chat) opens over the page; Inbox settings (board E15,
 * ?panel=settings) open in the panel. A story link sent from a share dialog (?share=, GAPS-7a)
 * shows a notice above the Inbox and rides along while a chat is picked. The old /messages and
 * /notifications addresses forward here (router.tsx).
 * Who shows it: the router, at /inbox. What it calls: useInbox, InboxListColumn, InboxPanel and
 * InboxNewChatDialog and SharedLinkNotice.
 */
import { Link, useSearchParams } from 'react-router';

import { PageContainer } from '@/components/ui/PageContainer';
import { useMyNames } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';
import { SharedLinkNotice } from '@/features/messages/components/SharedLinkNotice';
import type { AppNotification } from '@/features/notifications/api/notifications';
import { useMarkNotificationsRead } from '@/features/notifications/hooks/useMarkNotificationsRead';
import { sharedPathFrom, shareParameter } from '@/lib/storyLinks';

import { useInbox, type InboxState } from '../hooks/useInbox';
import { filterFromAddress, inboxHref, isPanelInUse, type InboxFilter } from '../lib/inboxItems';
import { useInboxTranslation } from '../registerInboxTranslations';

import { InboxListColumn } from './InboxListColumn';
import { InboxNewChatDialog } from './InboxNewChatDialog';
import { InboxPanel } from './InboxPanel';

/**
 * What the address says: the filter, the chat, note or first reader's answers open, and whether Inbox settings or the New
 * chat dialog are open.
 *
 * @returns the filter, the chat's username, the note's id, the two switches and a way to change
 *   the filter
 */
function useInboxAddress() {
  const [query, setQuery] = useSearchParams();
  const filter = filterFromAddress(query.get('show'));
  const chatHandle = query.get('chat');
  const noteId = query.get('note');
  const answersId = query.get('answers');
  // A story link being sent into a chat (GAPS-7a) stays in every Inbox link until it is sent.
  const share = sharedPathFrom(query.get(shareParameter));
  // Inbox settings in the panel (board E15) and the New chat dialog (board E14).
  const isSettingsOpen = query.get('panel') === 'settings';
  const isNewChatOpen = query.get('dialog') === 'new-chat';
  /** Pressing a filter keeps what is open, so the panel doesn't jump. */
  const choose = (next: InboxFilter) => {
    const panel = isSettingsOpen ? 'settings' : null;
    const href = inboxHref({
      filter: next,
      chat: chatHandle,
      note: noteId,
      answers: answersId,
      panel,
      share,
    });
    setQuery(new URLSearchParams(href.split('?')[1] ?? ''));
  };
  /** Takes the New chat dialog out of the address, keeping everything else (Escape, ×, Cancel). */
  const closeNewChat = () => {
    if (!isNewChatOpen) return;
    const panel = isSettingsOpen ? 'settings' : null;
    const href = inboxHref({
      filter,
      chat: chatHandle,
      note: noteId,
      answers: answersId,
      panel,
      share,
    });
    setQuery(new URLSearchParams(href.split('?')[1] ?? ''));
  };
  return {
    filter,
    chatHandle,
    noteId,
    answersId,
    share,
    isSettingsOpen,
    isNewChatOpen,
    choose,
    closeNewChat,
  };
}

/**
 * What is open: the note (once it is among the notes loaded) and the open row's key, so the list
 * can mark it.
 *
 * @param inbox - the Inbox's items
 * @param chatHandle - the chat open, or null
 * @param noteId - the note open, or null
 * @param answersId - the first reader's answers open, or null: the note that tells of them
 * @returns the note, or null, and the open row's key, or null
 */
function openItemOf(
  inbox: InboxState,
  { chatHandle, noteId, answersId }: Record<'chatHandle' | 'noteId' | 'answersId', string | null>,
) {
  const isOpenNote = ({ id, firstReader }: AppNotification) =>
    id === noteId || (answersId !== null && firstReader?.id === answersId);
  const openNote =
    inbox.items.find((item) => item.kind === 'note' && isOpenNote(item.notification)) ?? null;
  const note = openNote?.kind === 'note' ? openNote.notification : null;
  if (chatHandle !== null) return { note, openKey: `chat:${chatHandle.toLowerCase()}` };
  return { note, openKey: openNote?.key ?? null };
}

/**
 * The Inbox for a signed-in reader.
 *
 * @returns the list column and the panel
 */
function InboxBody() {
  const address = useInboxAddress();
  const inbox = useInbox();
  const mark = useMarkNotificationsRead();
  const { names } = useMyNames();
  const ownHandle = names?.handle ?? null;
  const markRead = mark.markRead;
  const { note, openKey } = openItemOf(inbox, address);
  // The Inbox as it is now, for the New chat and settings links beside the title.
  const here = {
    filter: address.filter,
    chat: address.chatHandle,
    note: address.noteId,
    answers: address.answersId,
    share: address.share,
  };
  const isSomethingOpen = isPanelInUse({ ...address, note });
  return (
    <>
      <SharedLinkNotice hasOpenChat={address.chatHandle !== null} />
      <div className="grid min-w-0 grid-cols-1 items-start gap-6 lg:grid-cols-[460px_minmax(0,1fr)]">
        <InboxListColumn
          inbox={inbox}
          filter={address.filter}
          onChoose={address.choose}
          openKey={openKey}
          ownHandle={ownHandle}
          onOpenNote={markRead}
          mark={mark}
          isHiddenOnPhones={isSomethingOpen}
          newChatHref={inboxHref({ ...here, dialog: 'new-chat' })}
          settingsHref={inboxHref({ ...here, panel: 'settings' })}
        />
        <InboxPanel
          filter={address.filter}
          chatHandle={address.chatHandle}
          note={note}
          answersId={address.answersId}
          ownHandle={ownHandle}
          onOpenNote={markRead}
          isSettingsOpen={address.isSettingsOpen}
        />
        <InboxNewChatDialog isOpen={address.isNewChatOpen} onClose={address.closeNewChat} />
      </div>
    </>
  );
}

/**
 * Renders the page: the Inbox when signed in, a log-in line when not.
 *
 * @returns the page
 */
export function InboxPage() {
  const { t } = useInboxTranslation();
  const { userId, isKnown } = useSession();
  return (
    <PageContainer className="flex flex-col gap-6 pt-6 pb-16">
      <title>{t('documentTitle')}</title>
      {isKnown && userId === null && (
        <div className="flex flex-col gap-2 pt-6">
          <h1 className="m-0 page-title">{t('title')}</h1>
          <p className="m-0 text-ink-muted">
            {t('signedOut')}{' '}
            <Link to="/sign-in?next=/inbox" className="text-link underline">
              {t('logIn')}
            </Link>
          </p>
        </div>
      )}
      {userId !== null && <InboxBody />}
    </PageContainer>
  );
}
