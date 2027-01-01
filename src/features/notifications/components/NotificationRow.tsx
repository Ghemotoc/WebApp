/**
 * NotificationRow: the parts of one note's row that the Inbox's note rows draw (story S1-E7-01;
 * user story 4.1; new-look board E11-Inbox, NEWLOOK-9a): the start (avatar, icon or the team's
 * letter) and the words. The old Notifications page and its own rows retired into the Inbox.
 *
 * The words: the sentence "<b>who</b> what" with the titles in it in bold (emphasisedWords), a
 * quote in the reading face (Literata italic, muted) when there is one, and a line with the time
 * only. Rows from the team (moderation
 * decisions, the account's own news) start with a plum circle with the product's first letter,
 * so a moderator is never shown; their one action ("Read the reasons") is written in the
 * sentence as a link-coloured phrase, as the board does. A "new rank" row also names the rank in
 * its pill (IDEAS-3a; no sticker). A row whose item is gone (no address) is plain text.
 * Who uses it: InboxNoteRow. What it calls: lib/notificationText.ts and lib/emphasisedWords.ts
 * for the words, PersonAvatar, NotificationIcon or BrandInitial at the start.
 */

import { brand } from '@/config/brand';
import { timeAgo } from '@/features/comments/lib/timeAgo';
import { PersonAvatar } from '@/features/avatars/components/PersonAvatar';
import { RankChip } from '@/features/forums/components/RankChip';

import type { AppNotification } from '../api/notifications';
import { emphasisedWords, titlesOf } from '../lib/emphasisedWords';
import type { NotificationText } from '../lib/notificationText';
import { useNotificationsTranslation } from '../registerNotificationsTranslations';

import { NotificationIcon } from './NotificationIcon';

/**
 * The sentence: who in bold, then what happened with its titles in bold, then the action, where the
 * kind has one ("Read the reasons", "See the requests"), as a link word at the end.
 *
 * @returns the sentence
 */
function Sentence({
  text,
  notification,
}: {
  text: NotificationText;
  notification: AppNotification;
}) {
  const pieces = emphasisedWords(text.what, titlesOf(notification));
  return (
    <span className="type-body text-ink">
      <b>{text.who}</b>{' '}
      {pieces.map((piece, index) =>
        // The pieces never reorder, so their place is a safe key.
        piece.isTitle ? <b key={index}>{piece.text}</b> : <span key={index}>{piece.text}</span>,
      )}
      {text.actionLabel !== null && (
        <>
          {' '}
          <span className="text-link underline">{text.actionLabel}</span>
        </>
      )}
    </span>
  );
}

/**
 * The words of the row: the sentence, the quote and the time.
 *
 * @returns the row's text
 */
export function RowWords({
  text,
  notification,
}: {
  text: NotificationText;
  notification: AppNotification;
}) {
  const { t, i18n } = useNotificationsTranslation();
  return (
    <>
      <Sentence text={text} notification={notification} />
      {text.quote !== null && text.quote !== '' && (
        <span className="member-words font-story type-body text-ink-muted italic [font-synthesis-style:none]">
          “{text.quote}”
        </span>
      )}
      <span className="flex flex-wrap items-center gap-x-3 gap-y-2 type-meta">
        <time dateTime={notification.at}>{timeAgo(notification.at, i18n.language)}</time>
        {/* The rank just reached, in the same pill as on the profile (IDEAS-3a). */}
        {notification.writerRank !== null && <RankChip rank={notification.writerRank} />}
        {!notification.isRead && <span className="sr-only">{t('unread')}</span>}
      </span>
    </>
  );
}

/**
 * The plum circle with the product's first letter, for rows from the team (board E11's "g").
 *
 * @returns the decorative circle
 */
function BrandInitial() {
  return (
    <span
      aria-hidden="true"
      className="inline-flex size-9 flex-none items-center justify-center rounded-full bg-primary type-meta font-semibold text-on-primary"
    >
      {brand.productName.slice(0, 1)}
    </span>
  );
}

/**
 * The start of the row: the team's circle, the first person's avatar, or the category icon when
 * the row names nobody (staff decisions never show who made them).
 *
 * @returns the decorative avatar or icon
 */
export function RowStart({ notification }: { notification: AppNotification }) {
  const firstActor = notification.actors[0];
  if (notification.category === 'staff') return <BrandInitial />;
  if (firstActor === undefined) return <NotificationIcon category={notification.category} />;
  return <PersonAvatar name={firstActor.displayName} handle={firstActor.handle} size="medium" />;
}
