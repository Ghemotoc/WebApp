/**
 * InboxNotePanel: a note open in the panel beside the Inbox list (NEWLOOK-9a; board E12).
 *
 * As the board draws it: who wrote it and where (the header on the box colour), the note's words
 * in the reading face, "Open in chapter 2", which goes to the exact paragraph, and a reply that
 * goes into the chapter's notes, not into Messages. A note never becomes a chat. Opening an
 * unread note marks it read.
 * Who shows it: InboxPanel. What it calls: notificationText (notifications) and InboxNoteReply.
 */
import { useEffect, useEffectEvent } from 'react';
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { PersonAvatar } from '@/features/avatars/components/PersonAvatar';
import type { AppNotification } from '@/features/notifications/api/notifications';
import {
  notificationText,
  type NotificationText,
} from '@/features/notifications/lib/notificationText';
import { useNotificationsTranslation } from '@/features/notifications/registerNotificationsTranslations';

import type { NoteReplyTarget } from '../hooks/useNoteReply';
import { useInboxTranslation } from '../registerInboxTranslations';

import { InboxNoteReply } from './InboxNoteReply';

/**
 * "Open in chapter 2": the link to the exact place in the reader.
 *
 * @returns the link, or nothing when the place is gone
 */
function OpenInChapter({ href, position }: { href: string | null; position: number | null }) {
  const { t } = useInboxTranslation();
  if (href === null) return null;
  return (
    <Link to={href} className={buttonClassName({ variant: 'text' }, 'w-fit')}>
      {position === null ? t('note.openNote') : t('note.openIn', { number: position })}
    </Link>
  );
}

/**
 * The panel's header on the box colour: who wrote the note, and where.
 *
 * @returns the header
 */
function NoteHeader({
  notification,
  text,
}: {
  notification: AppNotification;
  text: NotificationText;
}) {
  const actor = notification.actors[0];
  return (
    <header className="flex min-h-20 items-center gap-3 bg-surface px-6 py-3">
      {actor !== undefined && (
        <PersonAvatar name={actor.displayName} handle={actor.handle} size="card" />
      )}
      <div className="flex min-w-0 flex-1 flex-col">
        <h2 id="inbox-panel-heading" className="m-0 type-label text-ink-heading">
          {text.who}
        </h2>
        <p className="m-0 type-meta">{text.what}</p>
      </div>
    </header>
  );
}

/**
 * The chapter and comment a reply answers, or null when the note's chapter or comment is gone.
 *
 * @param notification - the note
 * @returns the target
 */
function replyTargetOf(notification: AppNotification): NoteReplyTarget | null {
  if (notification.story === null || notification.chapter === null) return null;
  if (notification.commentId === null) return null;
  return {
    storySlug: notification.story.slug,
    chapterCode: notification.chapter.code,
    commentId: notification.commentId,
  };
}

/**
 * Renders the note.
 *
 * @param props.notification - the note (a note on a chapter, see opensInPanel)
 * @param props.ownHandle - the reader's username, for the sentence
 * @param props.onOpen - marks the note read
 * @returns the header and the note with its reply box
 */
export function InboxNotePanel(props: {
  notification: AppNotification;
  ownHandle: string | null;
  onOpen: (notificationId: string) => void;
}) {
  const { notification, onOpen } = props;
  const { t } = useNotificationsTranslation();
  const text = notificationText(t, notification, props.ownHandle);
  const target = replyTargetOf(notification);
  // Step 1: opening an unread note marks it read, once per note (an effect event, so a new
  // onOpen function on each render doesn't mark it again).
  const markOnce = useEffectEvent(() => {
    if (!notification.isRead) onOpen(notification.id);
  });
  useEffect(() => {
    markOnce();
  }, [notification.id]);
  return (
    <>
      <NoteHeader notification={notification} text={text} />
      <div className="flex flex-1 flex-col gap-5 p-6">
        {text.quote !== null && text.quote !== '' && (
          <blockquote className="m-0 rounded-card border border-border bg-paper px-6 py-5 font-story type-long text-ink">
            “{text.quote}”
          </blockquote>
        )}
        <OpenInChapter href={text.href} position={notification.chapter?.position ?? null} />
        {target !== null && (
          <InboxNoteReply name={notification.actors[0]?.displayName ?? text.who} target={target} />
        )}
      </div>
    </>
  );
}
