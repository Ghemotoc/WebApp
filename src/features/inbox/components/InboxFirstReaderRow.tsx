/**
 * InboxFirstReaderRow: a row about a chapter shared before it is published (story S1-E3-24; boards
 * D21c and D21e): a request to read it, the chapter itself, or a first reader's answers.
 *
 * It looks like a message row: who, what it is and when, then the story, and the chapter for the
 * writer. It never shows the chapter's words, a question or an answer (Vera, PRIVACY, 28 Dec 2026).
 * Who shows it: InboxList. What it calls: chapterHeading and the row parts.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { PersonAvatar } from '@/features/avatars/components/PersonAvatar';
import type { AppNotification } from '@/features/notifications/api/notifications';
import { chapterHeading } from '@/lib/chapter-kinds';
import { firstReadingAddress } from '@/lib/first-readers-addresses';
import { cn } from '@/lib/utils';

import { inboxHref, type InboxFilter, type InboxNoteItem } from '../lib/inboxItems';
import { useInboxTranslation } from '../registerInboxTranslations';

import { RowFirstLine, RowTextLine, rowBoxClasses } from './InboxRowParts';

/** What the row needs. */
export interface InboxFirstReaderRowProps {
  item: InboxNoteItem;
  filter: InboxFilter;
  isOpen: boolean;
  /** Marks the row read; called when an unread row is opened. */
  onOpen: (notificationId: string) => void;
}

/** The kind of row, as a key under row. */
function kindKeyOf(notification: AppNotification): string {
  if (notification.kind === 'first_reader_answered') return 'row.firstReaderAnswers';
  const isAsked = notification.firstReader?.isAsked === true;
  return isAsked ? 'row.firstReaderRequest' : 'row.firstReaderChapter';
}

/** Where the row leads: the panel for a request and for answers, the reader's page for a chapter. */
function hrefOf(notification: AppNotification, filter: InboxFilter): string {
  const part = notification.firstReader;
  if (notification.kind === 'first_reader_answered') {
    return inboxHref({ filter, answers: part?.id });
  }
  if (part?.isAsked === true) return inboxHref({ filter, note: notification.id });
  return firstReadingAddress(part?.id ?? '');
}

/** The story, and for the writer the chapter as well: "Under the Lift · Chapter 4". */
function useWhichChapter(notification: AppNotification): string {
  const { t } = useTranslation('reading');
  const story = notification.story?.title ?? '';
  const place = notification.firstReader?.chapter ?? null;
  return place === null ? story : `${story} · ${chapterHeading(t, place)}`;
}

/**
 * Renders the row.
 *
 * @returns the list item
 */
export function InboxFirstReaderRow({ item, filter, isOpen, onOpen }: InboxFirstReaderRowProps) {
  const { t } = useInboxTranslation();
  const { notification } = item;
  const whichChapter = useWhichChapter(notification);
  const person = notification.actors[0];
  const name = person?.displayName ?? '';
  return (
    <li>
      <Link
        to={hrefOf(notification, filter)}
        aria-current={isOpen ? 'true' : undefined}
        className={cn(rowBoxClasses, isOpen ? 'bg-hero' : 'hover:bg-tint')}
        onClick={() => {
          if (item.isUnread) onOpen(notification.id);
        }}
      >
        <PersonAvatar name={name} handle={person?.handle ?? ''} size="card" />
        <span className="flex min-w-0 flex-1 flex-col">
          <RowFirstLine
            name={name}
            what={t(kindKeyOf(notification))}
            at={item.at}
            isUnread={item.isUnread}
          />
          <RowTextLine text={whichChapter} />
        </span>
      </Link>
    </li>
  );
}
