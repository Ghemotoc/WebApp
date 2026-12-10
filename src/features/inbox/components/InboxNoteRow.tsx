/**
 * InboxNoteRow: one notification in the Inbox list (NEWLOOK-9a; board E11's inkwolf, corbu,
 * poppyverse and "ilinca.r, corbu and 10 others" rows).
 *
 * The first line names who (similar events fold into one row, as the database already groups
 * them) and when; the second says what happened, with the note's words in the reading face when
 * there are some. Board E11: "Notes open the exact place: a new chapter opens the reader, a note
 * opens the paragraph." A note on a chapter opens beside the list (board E12), where it can be
 * answered; every other note goes straight to its own page. Opening an unread note marks it read.
 * Rows from the team (decisions about the reader's posts) keep the team's words and never name a
 * moderator (S1-E10-04).
 * Who shows it: InboxList. What it calls: notificationText (notifications) and the row parts.
 */
import { Link } from 'react-router';

import { PersonAvatar } from '@/features/avatars/components/PersonAvatar';
import { RowStart, RowWords } from '@/features/notifications/components/NotificationRow';
import { notificationText } from '@/features/notifications/lib/notificationText';
import { useNotificationsTranslation } from '@/features/notifications/registerNotificationsTranslations';
import { cn } from '@/lib/utils';

import { inboxHref, opensInPanel, type InboxFilter, type InboxNoteItem } from '../lib/inboxItems';

import { useInboxTranslation } from '../registerInboxTranslations';

import { rowBoxClasses } from './InboxRowParts';

/** What a note row needs. */
export interface InboxNoteRowProps {
  item: InboxNoteItem;
  filter: InboxFilter;
  isOpen: boolean;
  /** The reader's own username, for "See who" on several new followers. */
  ownHandle: string | null;
  /** Marks the note read; called when an unread note is opened. */
  onOpen: (notificationId: string) => void;
}

/**
 * The words of the row: "New" in bold while unread, then the sentence, quote and time (RowWords,
 * from the notifications feature), so every kind of note keeps its own words and action ("Read the
 * reasons") in both languages.
 *
 * @returns the words
 */
function NoteWords({ item, ownHandle }: Pick<InboxNoteRowProps, 'item' | 'ownHandle'>) {
  const { t } = useNotificationsTranslation();
  const inbox = useInboxTranslation();
  const text = notificationText(t, item.notification, ownHandle);
  return (
    <span className="grid min-w-0 flex-1 gap-1">
      {item.isUnread && (
        <b className="type-meta text-ink-heading" aria-hidden="true">
          {inbox.t('row.new')}
        </b>
      )}
      <RowWords text={text} notification={item.notification} />
    </span>
  );
}

/**
 * Where a note goes: beside the list for a note on a chapter, its own page otherwise, or nowhere
 * when what it was about is gone.
 *
 * @returns the address, or null
 */
function useNoteHref({ item, filter, ownHandle }: InboxNoteRowProps): string | null {
  const { t } = useNotificationsTranslation();
  if (opensInPanel(item.notification)) return inboxHref({ filter, note: item.notification.id });
  return notificationText(t, item.notification, ownHandle).href;
}

/**
 * Renders the row.
 *
 * @returns the list item
 */
export function InboxNoteRow(props: InboxNoteRowProps) {
  const { item, isOpen, ownHandle, onOpen } = props;
  const href = useNoteHref(props);
  const firstActor = item.notification.actors[0];
  // The first person's face, or the team's circle (a decision never shows who made it).
  const avatar =
    firstActor === undefined || item.notification.category === 'staff' ? (
      <RowStart notification={item.notification} />
    ) : (
      <PersonAvatar name={firstActor.displayName} handle={firstActor.handle} size="card" />
    );
  if (href === null) {
    return (
      <li className={rowBoxClasses}>
        {avatar}
        <NoteWords item={item} ownHandle={ownHandle} />
      </li>
    );
  }
  return (
    <li>
      <Link
        to={href}
        aria-current={isOpen ? 'true' : undefined}
        className={cn(rowBoxClasses, isOpen ? 'bg-hero' : 'hover:bg-tint')}
        onClick={() => {
          if (item.isUnread) onOpen(item.notification.id);
        }}
      >
        {avatar}
        <NoteWords item={item} ownHandle={ownHandle} />
      </Link>
    </li>
  );
}
