/**
 * ThreadRow: one thread in a forum's list (bundle FORUMS-1, part b; S1-E8-02; board F03 of the
 * website new look, NEWLOOK-9b).
 *
 * Board F03 (kit .thrw): a hairline row of three columns: the starter's 40 px circle (a link to
 * their profile), the title with one meta line under it, and at the right the replies ("23
 * replies", the number in bold) over how many posts are new ("3 new", in bold). The meta line
 * starts with the states in bold (Pinned, Locked, Answered), then "by inkwolf" and "last reply
 * 12 min ago"; a locked thread says "read only" in place of its last reply. A pinned thread sits
 * on the Isabelline box (kit .thrw.pin). The new-posts dot is gone (Robert, 4 Dec 2026: new things
 * are words): a signed-in reader with nothing new hears "No new posts" instead.
 * A deleted account shows as "Deleted account" with no link; a user ID never.
 * An unread thread's link opens at its first new post (S1-E8-04 criterion 2).
 * Who uses it: ThreadList and ClassThreadRow (board G03). What it calls: PersonAvatar, MetaLine, boldNumber and the forum helpers.
 */
import { Link } from 'react-router';

import { MetaLine, type MetaFact } from '@/components/ui/MetaLine';
import { PersonAvatar } from '@/features/avatars/components/PersonAvatar';
import { timeAgo } from '@/features/comments/lib/timeAgo';
import { cn } from '@/lib/utils';
import { hasSome } from '@/lib/publicCounts';

import type { ForumPerson, ForumThreadSummary } from '../api/forumThreads';
import { boldNumber } from '../lib/boldNumber';
import { postAddress } from '../lib/forumAddresses';
import { nameOf } from '../lib/forumPeople';
import { useForumsTranslation } from '../registerForumsTranslations';

/** The forums translator. */
type Translate = ReturnType<typeof useForumsTranslation>['t'];

/**
 * The meta line's facts: the states in bold, who started it, then the last reply or "read only".
 *
 * @returns the facts
 */
function threadFacts(
  thread: ForumThreadSummary,
  t: Translate,
  language: string,
  extraStates: MetaFact[],
): MetaFact[] {
  const facts: MetaFact[] = [];
  // A state goes first and in bold, and the word carries it (CALM-2, MetaLine).
  if (thread.isSticky) facts.push({ text: t('list.pinned'), kind: 'state' });
  if (thread.isLocked) facts.push({ text: t('list.locked'), kind: 'state' });
  if (thread.isAnswered) facts.push({ text: t('list.answered'), kind: 'state' });
  // A caller's own states, such as a class homework's due moment (board G03).
  facts.push(...extraStates);
  facts.push({ text: t('list.by', { name: nameOf(thread.author, t('person.deleted')) }) });
  facts.push(
    thread.isLocked
      ? { text: t('list.readOnly') }
      : { text: t('list.lastReplyAgo', { time: timeAgo(thread.lastPostAt, language) }) },
  );
  return facts;
}

/**
 * The starter's circle, a link to their profile while the account has one.
 *
 * @returns the 40 px circle
 */
function StarterCircle({ person, deletedName }: { person: ForumPerson; deletedName: string }) {
  const circle = (
    <PersonAvatar name={nameOf(person, deletedName)} handle={person?.handle ?? null} size="about" />
  );
  if (person === null) return circle;
  return (
    <Link
      to={`/u/${person.handle}`}
      // A shortcut for the mouse only, left out for screen readers and the keyboard: a circle
      // named after the writer would not match its visible initials (axe), and the row's own
      // link already leads on.
      aria-hidden="true"
      tabIndex={-1}
      className="inline-flex size-10 rounded-full"
    >
      {circle}
    </Link>
  );
}

/**
 * The right column: the replies over how many are new (kit .thrw .rep).
 *
 * @returns the two lines; "No new posts" for screen readers when nothing is new
 */
function ReplyNumbers({ thread }: { thread: ForumThreadSummary }) {
  const { t, i18n } = useForumsTranslation();
  const replies = new Intl.NumberFormat(i18n.language).format(thread.replyCount);
  return (
    <p className="m-0 flex flex-col items-end gap-1 text-right type-meta">
      {/* Counted from the first reply on (S1-E20-02). */}
      {hasSome(thread.replyCount) && (
        <span>{boldNumber(t('list.replies', { count: thread.replyCount }), replies)}</span>
      )}
      {thread.isUnread === true && (
        <span className="font-semibold text-ink">
          {thread.newCount !== null && thread.newCount > 0
            ? t('list.newCount', { count: thread.newCount })
            : t('unread.newPosts')}
        </span>
      )}
      {thread.isUnread === false && <span className="sr-only">{t('unread.none')}</span>}
    </p>
  );
}

/**
 * Renders the row.
 *
 * @param props.forumSlug - the forum's address, for the thread's link
 * @param props.thread - the thread
 * @param props.extraStates - more bold states after Pinned and Locked (a class's "Due today,
 *   18:00", ClassThreadRow), none by default
 * @returns one list item
 */
export function ThreadRow({
  forumSlug,
  thread,
  extraStates = [],
}: {
  forumSlug: string;
  thread: ForumThreadSummary;
  extraStates?: MetaFact[];
}) {
  const { t, i18n } = useForumsTranslation();
  // An unread thread opens at its first new post (S1-E8-04 criterion 2).
  const address =
    thread.firstUnreadPost === null
      ? `/forums/${forumSlug}/${thread.number}`
      : postAddress(forumSlug, thread.number, thread.firstUnreadPost);
  return (
    <li
      className={cn(
        'grid grid-cols-[40px_minmax(0,1fr)_96px] items-center gap-3 border-b border-hairline px-1 py-3',
        // Pinned: the Isabelline box, 12 px corners, no line under it (kit .thrw.pin).
        thread.isSticky && 'mb-1 rounded-field border-b-transparent bg-surface px-4',
      )}
    >
      <StarterCircle person={thread.author} deletedName={t('person.deleted')} />
      <div className="flex min-w-0 flex-col gap-1">
        <Link
          to={address}
          className="type-label break-words text-ink-heading no-underline hover:underline"
        >
          {thread.title}
        </Link>
        <MetaLine facts={threadFacts(thread, t, i18n.language, extraStates)} />
      </div>
      <ReplyNumbers thread={thread} />
    </li>
  );
}
