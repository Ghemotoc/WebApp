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
 * Who shows it: the router, at /inbox. What it calls: useInbox, InboxListColumn and InboxPanel.
 */
import { Link, useSearchParams } from 'react-router';

import { PageContainer } from '@/components/ui/PageContainer';
import { useMyNames } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';
import { useMarkNotificationsRead } from '@/features/notifications/hooks/useMarkNotificationsRead';

import { useInbox } from '../hooks/useInbox';
import { filterFromAddress, inboxHref, type InboxFilter } from '../lib/inboxItems';
import { useInboxTranslation } from '../registerInboxTranslations';

import { InboxListColumn } from './InboxListColumn';
import { InboxPanel } from './InboxPanel';

/**
 * What the address says: the filter, and the chat or note open.
 *
 * @returns the filter, the chat's username, the note's id and a way to change the filter
 */
function useInboxAddress() {
  const [query, setQuery] = useSearchParams();
  const filter = filterFromAddress(query.get('show'));
  const chatHandle = query.get('chat');
  const noteId = query.get('note');
  /** Pressing a filter keeps what is open, so the panel doesn't jump. */
  const choose = (next: InboxFilter) => {
    const href = inboxHref({ filter: next, chat: chatHandle, note: noteId });
    setQuery(new URLSearchParams(href.split('?')[1] ?? ''));
  };
  return { filter, chatHandle, noteId, choose };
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
  // The open note, once it is among the notes loaded.
  const openNote =
    inbox.items.find((item) => item.kind === 'note' && item.notification.id === address.noteId) ??
    null;
  const note = openNote?.kind === 'note' ? openNote.notification : null;
  const isSomethingOpen = address.chatHandle !== null || note !== null;
  const openKey =
    address.chatHandle !== null
      ? `chat:${address.chatHandle.toLowerCase()}`
      : (openNote?.key ?? null);
  return (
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
      />
      <InboxPanel
        filter={address.filter}
        chatHandle={address.chatHandle}
        note={note}
        ownHandle={ownHandle}
        onOpenNote={markRead}
      />
    </div>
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
