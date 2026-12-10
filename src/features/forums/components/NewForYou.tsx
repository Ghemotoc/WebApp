/**
 * NewForYou: the "New for you" box in the forum index's side column (bundle FORUMS-1, part d;
 * story S1-E8-04; board 5.1 Forums).
 *
 * Since CALM-7c (board simplified/New-Together): the one box in the side column, with "Since the
 * last visit" as a meta line over the subheading "New for you", then one row per thread: its
 * title and a meta line with its forum and "3 new" in bold (a state, no gold pill). Each link opens
 * the thread at its first new post (criterion 2). With nothing new it says "You’re up to date."
 * Signed out, the box isn't shown.
 * Board F01 (NEWLOOK-9b; kit .fonew): the lilac hero box with its hero-line edge, the small capital
 * line "New for you · since the last visit" naming it, and rows divided by the hero line. The note
 * on where each link opens is gone with the board; the link still opens at the first new post.
 * Who uses it: ForumsPage and ForumPage. What it calls: useNewForYou → forum_new_for_you().
 */
import { useId } from 'react';
import { Link } from 'react-router';

import { MetaLine } from '@/components/ui/MetaLine';

import type { ForumNewThread } from '../api/forumReads';
import { useNewForYou } from '../hooks/useForumReads';
import { postAddress } from '../lib/forumAddresses';
import { useForumsTranslation } from '../registerForumsTranslations';

/**
 * One thread with new posts.
 *
 * @returns the row: the title as a link to the first new post, and its line
 */
function NewThreadRow({ thread }: { thread: ForumNewThread }) {
  const { t } = useForumsTranslation();
  return (
    <li className="flex flex-col gap-1 border-t border-hero-line py-3 first:border-t-0 last:pb-0">
      <Link
        to={postAddress(thread.forumSlug, thread.number, thread.firstUnreadPost)}
        className="type-body leading-5 font-semibold break-words text-ink-heading no-underline hover:underline"
      >
        {thread.title}
      </Link>
      <MetaLine
        facts={[
          { text: thread.forumName },
          { text: t('newForYou.count', { count: thread.newCount }), kind: 'state' },
        ]}
      />
    </li>
  );
}

/**
 * Renders the box, or nothing for a visitor.
 *
 * @returns the box
 */
export function NewForYou() {
  const { t } = useForumsTranslation();
  const { threads, loadFailed } = useNewForYou();
  // Together draws the box twice (one per layout), so each copy needs its own heading id.
  const headingId = useId();
  if (threads === null && !loadFailed) return null;
  return (
    <section
      aria-labelledby={headingId}
      className="flex flex-col rounded-card border border-hero-line bg-hero p-6"
    >
      {/* The small capital line names the box (kit .fonew .kick). */}
      <h2 id={headingId} className="eyebrow m-0 mb-1">
        {`${t('newForYou.heading')} · ${t('newForYou.eyebrow')}`}
      </h2>
      {loadFailed && <p className="m-0 mt-2 text-ink-muted">{t('newForYou.loadFailed')}</p>}
      {threads !== null && threads.length === 0 && (
        <p className="m-0 mt-2 text-ink-muted">{t('newForYou.empty')}</p>
      )}
      {threads !== null && threads.length > 0 && (
        <ul className="m-0 list-none p-0">
          {threads.map((thread) => (
            <NewThreadRow key={thread.number} thread={thread} />
          ))}
        </ul>
      )}
    </section>
  );
}
