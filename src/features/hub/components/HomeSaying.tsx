/**
 * HomeSaying: "What people are saying" on Home (NEWLOOK-3, board A01 of the website new look:
 * two posts side by side, each with who and where, the words in a white quote box and a link to
 * answer).
 *
 * The two newest comments left on the member's chapters, or answers to the member's comments,
 * that are still up, from the notifications the bell already reads. Each names who wrote it and
 * where, quotes its first words in the reading font and links to the comment itself ("Answer
 * corbu"). "View 12" opens every notification. With no such comment the section isn't drawn, so a
 * new member never sees an empty box.
 * Who shows it: MemberHomePage. What it calls: useNotifications (my_notifications()),
 * notificationText (the same words and link as the notifications page) and timeAgo.
 */
import { Link } from 'react-router';

import { timeAgo } from '@/features/comments/lib/timeAgo';
import type { AppNotification } from '@/features/notifications/api/notifications';
import { useNotifications } from '@/features/notifications/hooks/useNotifications';
import { notificationText } from '@/features/notifications/lib/notificationText';
import { useNotificationsTranslation } from '@/features/notifications/registerNotificationsTranslations';
import { firstLetterOf } from '@/lib/first-letter';

import { useHubTranslation } from '../registerHubTranslations';

import { HomeSectionHead } from './HomeSectionHead';

/** The kinds that carry someone's words about the member's writing or comments. */
const sayingKinds: ReadonlySet<AppNotification['kind']> = new Set([
  'comment_on_chapter',
  'comment_reply',
]);

/** How many posts the section shows (board A01: two). */
const postLimit = 2;

/**
 * One post: who and where, when, the quoted words and the link to answer.
 *
 * @param props.notification - the comment's notification
 * @returns the article
 */
function SayingPost({ notification }: { notification: AppNotification }) {
  const { t, i18n } = useHubTranslation();
  const { t: notificationsT } = useNotificationsTranslation();
  const text = notificationText(notificationsT, notification, null);
  const firstName = notification.actors[0]?.displayName ?? text.who;
  return (
    <article className="box-surface flex min-w-0 flex-col gap-3 rounded-card p-6">
      <div className="flex items-center gap-3">
        {/* The first letter in a round face; the name beside it says who it is. */}
        <span
          aria-hidden="true"
          className="inline-flex size-10 shrink-0 items-center justify-center rounded-full border border-hairline bg-paper font-semibold text-ink-heading"
        >
          {firstLetterOf(firstName).toUpperCase()}
        </span>
        <div className="min-w-0">
          <p className="m-0 break-words text-ink">
            <b className="font-semibold text-ink-heading">{text.who}</b> {text.what}
          </p>
          <p className="m-0 type-meta text-ink-muted">{timeAgo(notification.at, i18n.language)}</p>
        </div>
      </div>
      <blockquote className="m-0 rounded-field border border-hairline bg-paper px-4 py-3 font-story type-long text-ink-heading">
        {t('hub.home.saying.quote', { words: notification.commentExcerpt })}
      </blockquote>
      {text.href !== null && (
        <Link to={text.href} className="self-start font-semibold text-link underline">
          {t('hub.home.saying.answer', { name: firstName })}
        </Link>
      )}
    </article>
  );
}

/**
 * Renders the section, or nothing when no comment waits.
 *
 * @returns the section or null
 */
export function HomeSaying() {
  const { t } = useHubTranslation();
  const { notifications } = useNotifications();
  // Step 1: comments that are still up, newest first, as the bell lists them.
  const sayings = notifications.filter(
    (notification) => sayingKinds.has(notification.kind) && notification.commentExcerpt !== null,
  );
  if (sayings.length === 0) return null;
  // Step 2: two of them side by side from 640 px, one above the other on a phone.
  return (
    <section aria-labelledby="home-saying" className="flex flex-col gap-4">
      <HomeSectionHead
        headingId="home-saying"
        heading={t('hub.home.saying.heading')}
        linkTo="/inbox?show=notes"
        linkWords={t('hub.home.saying.view', { count: sayings.length })}
      />
      <div className="grid gap-4 sm:grid-cols-2">
        {sayings.slice(0, postLimit).map((notification) => (
          <SayingPost key={notification.id} notification={notification} />
        ))}
      </div>
    </section>
  );
}
