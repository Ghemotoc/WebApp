/**
 * ThreadList: a forum's threads, latest activity first, with "Start a thread" (bundle FORUMS-1,
 * part b; S1-E8-02; board 5.1), the order and "7 of 312 threads" (BOOKS-7, boards F03 and F08).
 * Board F03 (NEWLOOK-9b; kit .thhead, .seg, .thrws): no card; "Threads" in 24/30 with the order
 * as segmented buttons beside it (Latest activity, Newest threads, Most replies), the rows on
 * hairlines, then "Show more threads" with "7 of 312 threads" beside it. A forum's page has New
 * thread in its own heading, so it hides "Start a thread" here (canStart false).
 *
 * Threads with the newest post come first and never close on their own (Q45); the reader may
 * pick newest or most replies first instead. "Show more threads" reads the next page. Signed out, the button says to log in; a read-only account sees
 * it too and is told why on the next page.
 * Who uses it: ForumPage, for a forum or subforum (a category holds forums, not threads), and
 * SpacePage for a space's threads (FORUMS-2a, S1-E8-06), whose "New thread" opens the space's own
 * page (startAddress) and whose heading and note come from the space.
 * What it calls: useThreadList → forum_thread_list(), ThreadSortSegments and ThreadListMore.
 */
import { useState } from 'react';
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { Notice } from '@/components/ui/Notice';
import { useSession } from '@/features/auth/hooks/useSession';

import type { ThreadSort } from '../api/forumThreads';
import { useThreadList } from '../hooks/useForumThreads';
import { useForumsTranslation } from '../registerForumsTranslations';

import { ThreadListMore } from './ThreadListMore';
import { ThreadRow } from './ThreadRow';
import { ThreadSortSegments } from './ThreadSortSegments';

/** The link style of "Start a thread": the main button. */
const startLink = buttonClassName();

/**
 * "Start a thread", or the way to log in first.
 *
 * @param props.startAddress - where "Start a thread" goes
 * @returns the link
 */
function StartThreadLink({ startAddress }: { startAddress: string }) {
  const { t } = useForumsTranslation();
  const { userId } = useSession();
  if (userId === null)
    return (
      <Link to="/sign-in" className={startLink}>
        {t('list.logInToStart')}
      </Link>
    );
  return (
    <Link to={startAddress} className={startLink}>
      {t('list.start')}
    </Link>
  );
}

/** What the list needs. */
export interface ThreadListProps {
  /** The forum's address. */
  forumSlug: string;
  /** Where "Start a thread" goes; a forum's own new-thread page when left out. */
  startAddress?: string;
  /** A line under the heading (a space's "Only members can post here"), or nothing. */
  note?: string;
  /** False hides "Start a thread" (a space the reader can't post in and can't join). */
  canStart?: boolean;
}

/** The heading row's own needs: the list's props plus the order picked. */
interface ThreadListHeadingProps extends ThreadListProps {
  sort: ThreadSort;
  onSortChange: (sort: ThreadSort) => void;
}

/**
 * The heading row: "Threads", the order, "Start a thread" where it shows, and the optional note.
 *
 * @returns the heading row
 */
function ThreadListHeading(props: ThreadListHeadingProps) {
  const { forumSlug, startAddress, note, canStart = true, sort, onSortChange } = props;
  const { t } = useForumsTranslation();
  return (
    <div className="flex flex-wrap items-center justify-between gap-4">
      <h2 id="thread-list-heading" className="m-0 type-heading">
        {t('list.heading')}
      </h2>
      <div className="flex flex-wrap items-center gap-3">
        <ThreadSortSegments
          name={`thread-sort-${forumSlug}`}
          value={sort}
          onChange={onSortChange}
        />
        {canStart && <StartThreadLink startAddress={startAddress ?? `/forums/${forumSlug}/new`} />}
      </div>
      {note !== undefined && <p className="m-0 w-full type-body text-ink-muted">{note}</p>}
    </div>
  );
}

/**
 * Renders the list.
 *
 * @returns a section with the heading, the order and the threads
 */
export function ThreadList({ forumSlug, startAddress, note, canStart = true }: ThreadListProps) {
  const { t } = useForumsTranslation();
  const [sort, setSort] = useState<ThreadSort>('latest');
  const list = useThreadList(forumSlug, sort);
  const shownCount = list.threads?.length ?? 0;
  return (
    <section aria-labelledby="thread-list-heading" className="flex flex-col gap-4">
      <ThreadListHeading
        forumSlug={forumSlug}
        startAddress={startAddress}
        note={note}
        canStart={canStart}
        sort={sort}
        onSortChange={setSort}
      />
      {list.loadFailed && <Notice tone="error">{t('list.loadFailed')}</Notice>}
      {list.threads !== null && list.threads.length === 0 && (
        <p className="m-0 type-body text-ink-muted">{t('forum.noThreads')}</p>
      )}
      {list.threads !== null && list.threads.length > 0 && (
        <ul className="m-0 list-none border-t border-hairline p-0">
          {list.threads.map((thread) => (
            <ThreadRow key={thread.number} forumSlug={forumSlug} thread={thread} />
          ))}
        </ul>
      )}
      {shownCount > 0 && (
        <ThreadListMore
          shown={shownCount}
          total={Math.max(list.total, shownCount)}
          hasMore={list.hasMore}
          isLoadingMore={list.isLoadingMore}
          onShowMore={list.showMore}
        />
      )}
    </section>
  );
}
