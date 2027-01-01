/**
 * ThreadHeader: a thread's breadcrumb, title, "Started by … · 14 October · 23 replies · 412
 * views" and its buttons (bundle FORUMS-1, part b; S1-E8-02; NEWLOOK-9b, board F05).
 *
 * Board F05: the breadcrumb ends in "Thread", the title is the display heading, the line under it
 * is in the meta type with the starter's name as a link, then Follow thread, First new post (only
 * while something is new) and the thread's Report button (rule 6) as quiet buttons. A thread
 * staff hid shows its starter a note; nobody else sees it.
 * A class assignment shows its due day under the title, "Due Friday 14 Nov" (MUST-1d).
 * CALM-9b: the due moment is a deadline in a meta line (bold, in the warning colour), not a pill.
 * Who uses it: ThreadPage. What it calls: ForumBreadcrumb, ThreadFollowButton, ReportButton
 * (rule 6), dueMomentText.
 */
import { Trans } from 'react-i18next';
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { MetaLine } from '@/components/ui/MetaLine';
import { ReportButton } from '@/features/reporting/components/ReportButton';
import { dueMomentText } from '@/features/spaces/lib/assignmentDue';
import { hasSome } from '@/lib/publicCounts';

import type { ForumEntry } from '../api/forumIndex';
import type { ForumThreadHeader } from '../api/forumThreads';
import { threadDay } from '../lib/forumDates';
import { nameOf } from '../lib/forumPeople';
import { useForumsTranslation } from '../registerForumsTranslations';

import { ForumBreadcrumb } from './ForumBreadcrumb';
import { ThreadFollowButton } from './ThreadFollowButton';

/**
 * "Started by inkwolf · 14 October · 23 replies · 412 views".
 *
 * @param props.thread - the thread
 * @returns the line
 */
function StartedByLine({ thread }: { thread: ForumThreadHeader }) {
  const { t, i18n } = useForumsTranslation();
  const author = thread.author;
  const nameElement =
    author === null ? (
      <span />
    ) : (
      <Link to={`/u/${author.handle}`} className="text-link underline" />
    );
  return (
    <p className="m-0 type-meta text-ink-muted">
      <Trans
        t={t}
        i18nKey="thread.startedBy"
        values={{
          name: nameOf(author, t('person.deleted')),
          date: threadDay(thread.createdAt, i18n.language),
        }}
        components={{ author: nameElement }}
      />
      {/* S1-E20-02: each total shows from the first one. */}
      {hasSome(thread.replyCount) && ` · ${t('thread.replies', { count: thread.replyCount })}`}
      {hasSome(thread.viewCount) && ` · ${t('thread.views', { count: thread.viewCount })}`}
    </p>
  );
}

/**
 * The row of quiet buttons under the line: Follow thread, First new post and Report.
 *
 * @param props.thread - the thread
 * @param props.firstNewPost - the first post new when the page opened, or null
 * @returns the row
 */
function ThreadButtons({
  thread,
  firstNewPost,
}: {
  thread: ForumThreadHeader;
  firstNewPost: number | null;
}) {
  const { t } = useForumsTranslation();
  return (
    <div className="flex flex-wrap items-start gap-3">
      <ThreadFollowButton threadNumber={thread.number} isFollowing={thread.isFollowing} />
      {/* The permalink reads as far as that post, then scrolls to it and focuses it. */}
      {firstNewPost !== null && (
        <Link to={`?post=${firstNewPost}`} className={buttonClassName({ variant: 'secondary' })}>
          {t('thread.firstNew')}
        </Link>
      )}
      {!thread.isMine && (
        <ReportButton
          itemType="forum_thread"
          itemReference={thread.id}
          itemLabel={t('thread.reportLabel', { title: thread.title })}
        />
      )}
    </div>
  );
}

/**
 * Renders the heading.
 *
 * @param props.thread - the thread
 * @param props.path - its forums, from the category down
 * @param props.firstNewPost - the first post new to the reader when the page opened, or null
 * @returns the header
 */
export function ThreadHeader({
  thread,
  path,
  firstNewPost,
}: {
  thread: ForumThreadHeader;
  path: ForumEntry[];
  firstNewPost: number | null;
}) {
  const { t, i18n } = useForumsTranslation();
  return (
    <header className="relative flex flex-col gap-3">
      <ForumBreadcrumb path={path} current={t('thread.crumb')} space={thread.space} />
      {/* A title with no spaces in it wraps instead of pushing the page sideways (rule 21). */}
      <h1 className="m-0 type-display wrap-anywhere">{thread.title}</h1>
      {thread.dueAt !== null && (
        <MetaLine
          facts={[
            {
              text: t('thread.due', { day: dueMomentText(thread.dueAt, i18n.language) }),
              kind: 'deadline',
            },
          ]}
        />
      )}
      <StartedByLine thread={thread} />
      <ThreadButtons thread={thread} firstNewPost={firstNewPost} />
      {thread.state === 'hidden' && (
        <p className="m-0 type-body font-semibold text-ink-muted">{t('thread.hiddenNote')}</p>
      )}
    </header>
  );
}
