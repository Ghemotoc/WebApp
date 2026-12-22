/**
 * ThreadPage: one thread with its numbered posts, at /forums/:forumSlug/:threadNumber (bundle
 * FORUMS-1, part b; S1-E8-02; board 5.2 Forum thread).
 *
 * Who shows it: the router; a forum's list, the index's latest post and every permalink link here.
 * What it shows: the heading, the posts in order (#1, #2…), "Show more replies", the reply card,
 * and the side column. A permalink (?post=7) reads at least as far as #7 and scrolls to it and
 * focuses it (criterion 3). An address with the wrong forum moves to the right one. Anyone can
 * read; signed out, the reply card says to log in. Part c keeps the posts picked to quote, which
 * each post's buttons change and the reply card sends (S1-E8-03). Part d marks the thread read
 * up to the last post on screen for a signed-in reader (useMarkThreadRead, S1-E8-04). Part e
 * shows the locked note instead of the reply box, and the moderator tools to moderation staff
 * (ThreadModeration, S1-E8-05). FORUMS-2a: a thread in a space lives at
 * /forums/space-<space>/<n>, its breadcrumb goes through the space and its reply card says how to
 * join (S1-E8-06). IDEAS-3f links the reply the starter marked "This answered it" above the posts
 * (ThreadAnswerNote, IDEA-20261102-8). GAPS-9 shows the forum's rules thread in a strip under
 * the heading (ThreadRulesStrip). GROWTH-4: a visitor who isn't logged in reads the opening post
 * and 2 replies, then a card asks them to get in for the rest (ThreadMembersOnlyNote).
 * What it calls: useForumThread → forum_thread(); useForumIndex for the breadcrumb;
 * useQuotePicks.
 */
import { useEffect, useState } from 'react';
import { Link, Navigate, useParams, useSearchParams } from 'react-router';

import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { PageAdSlot } from '@/features/ads/components/PageAdSlot';
import { ClassRepliesPanel } from '@/features/spaces/components/ClassRepliesPanel';

import type { ForumPost, ForumThreadHeader } from '../api/forumThreads';
import { useForumIndex } from '../hooks/useForumIndex';
import { useMarkThreadRead } from '../hooks/useForumReads';
import { useForumThread } from '../hooks/useForumThreads';
import { useQuotePicks } from '../hooks/useQuotePicks';
import { useRecordThreadView } from '../hooks/useRecordThreadView';
import { forumPath } from '../lib/forumTree';
import { useForumsTranslation } from '../registerForumsTranslations';

import { ForumPostCard } from './ForumPostCard';
import { ForumPostingHint } from './ForumPostingHint';
import { ReplyForm } from './ReplyForm';
import { ThreadAnswerNote } from './ThreadAnswerNote';
import { ThreadHeader } from './ThreadHeader';
import { ThreadMembersOnlyNote } from './ThreadMembersOnlyNote';
import { ThreadModeration } from './ThreadModeration';
import { ThreadRulesStrip } from './ThreadRulesStrip';
import { ThreadSidePanel } from './ThreadSidePanel';
import { useFooterPageValues } from '@/app/shell/useFooterPageValues';

/**
 * The permalink's post number from the address.
 *
 * @param value - the "post" search parameter
 * @returns the number, or null when there is none or it isn't a whole number from 1
 */
function permalinkPost(value: string | null): number | null {
  const number = Number(value);
  return value !== null && Number.isInteger(number) && number >= 1 ? number : null;
}

/**
 * Scrolls to and focuses the permalink's post once it is on the page.
 *
 * @param posts - the posts shown
 * @param wanted - the permalink's post number, or null
 */
function useScrollToPost(posts: ForumPost[], wanted: number | null) {
  const isShown = wanted !== null && posts.some((post) => post.number === wanted);
  useEffect(() => {
    if (!isShown) return;
    const card = document.getElementById(`post-${wanted}`);
    card?.scrollIntoView({ block: 'start' });
    card?.focus({ preventScroll: true });
  }, [isShown, wanted]);
}

/**
 * The first post new to the reader when the thread first loaded (board F05). It is kept while the
 * page stays open: opening the thread marks it read, and the next load would no longer know it.
 *
 * @param thread - the thread once loaded, or undefined/null before
 * @returns the post number, or null when nothing was new
 */
function useFirstNewPost(thread: ForumThreadHeader | null | undefined): number | null {
  const [kept, setKept] = useState<{ threadId: string; post: number | null } | null>(null);
  const threadId = thread?.id ?? null;
  // Step 1: a newly loaded thread (or another thread) sets what is kept, once.
  if (thread !== undefined && thread !== null && kept?.threadId !== thread.id) {
    setKept({ threadId: thread.id, post: thread.firstUnreadPost });
  }
  // Step 2: only the kept value of this thread counts.
  return kept !== null && kept.threadId === threadId ? kept.post : null;
}

/**
 * "New since the last visit" above the first new post (board F05): a line in the link colour.
 *
 * @returns the line
 */
function NewSinceLine() {
  const { t } = useForumsTranslation();
  return (
    <p className="m-0 mb-4 flex items-center gap-4 type-meta font-semibold text-link before:h-px before:flex-1 before:bg-current after:h-px after:flex-1 after:bg-current">
      {t('thread.newSince')}
    </p>
  );
}

/**
 * The posts, "Show more replies" and the reply card.
 *
 * @returns the main column
 */
function ThreadPosts({
  read,
  threadNumber,
  firstNewPost,
}: {
  read: ReturnType<typeof useForumThread>;
  threadNumber: number;
  firstNewPost: number | null;
}) {
  const { t } = useForumsTranslation();
  const quotePicks = useQuotePicks();
  const thread = read.thread;
  if (thread === undefined || thread === null) return null;
  // Quoting is for readers who may reply; everyone else sees no quote buttons.
  const picksForPosts = thread.canReply ? quotePicks : null;
  return (
    <div className="flex min-w-0 flex-col gap-4">
      <ThreadAnswerNote thread={thread} />
      <ol className="m-0 flex list-none flex-col gap-4 p-0">
        {read.posts.map((post) => (
          <li key={post.id}>
            {/* Not above #1: then the whole thread is new and the line would say nothing. */}
            {post.number === firstNewPost && post.number > 1 && <NewSinceLine />}
            <ForumPostCard
              post={post}
              forumSlug={thread.forumSlug}
              threadNumber={threadNumber}
              threadTitle={post.number === 1 ? thread.title : null}
              quotePicks={picksForPosts}
              spaceThreadId={thread.space !== null ? thread.id : null}
            />
          </li>
        ))}
      </ol>
      {read.hasMore && (
        <div className="flex">
          <Button variant="secondary" onClick={read.showMore} disabled={read.isLoadingMore}>
            {t('thread.showMore')}
          </Button>
        </div>
      )}
      {read.moreForMembers && <ThreadMembersOnlyNote />}
      <ReplyForm
        target={{ forumSlug: thread.forumSlug, threadNumber, posts: read.posts, quotePicks }}
        canReply={thread.canReply}
        lock={thread.lock}
        space={thread.space}
      />
    </div>
  );
}

/**
 * "This thread isn't here", with the way back to the forum.
 *
 * @param props.forumSlug - the forum in the address
 * @returns the note
 */
function ThreadNotFound({ forumSlug }: { forumSlug: string }) {
  const { t } = useForumsTranslation();
  return (
    <div className="flex flex-col items-start gap-3">
      <h1 className="m-0 type-title font-bold">{t('thread.notFound')}</h1>
      <Link
        to={`/forums/${forumSlug}`}
        className="inline-flex min-h-6 items-center text-link underline"
      >
        {t('forum.back')}
      </Link>
    </div>
  );
}

/**
 * The thread, once it has loaded: its heading, posts and side column.
 *
 * @returns the page's body
 */
function ThreadContent({
  read,
  threadNumber,
}: {
  read: ReturnType<typeof useForumThread>;
  threadNumber: number;
}) {
  const { entries } = useForumIndex();
  const thread = read.thread;
  const firstNewPost = useFirstNewPost(thread);
  // FOOTER-SEO-1: the footer's summary names the thread and its forum.
  const forumName =
    entries === null || !thread ? '' : (forumPath(entries, thread.forumSlug).at(-1)?.name ?? '');
  useFooterPageValues(thread ? { threadTitle: thread.title, forumName } : null);
  if (thread === undefined || thread === null)
    return <PagePlaceholder shape="people" isInsidePage />;
  const path = entries === null ? [] : forumPath(entries, thread.forumSlug);
  return (
    // Board F05 (NEWLOOK-9b): the heading and posts in the main column, the facts in the 400 px
    // side column from 1200 px.
    <div className="grid items-start gap-12 min-[1200px]:grid-cols-[minmax(0,1fr)_400px]">
      {/* FOOTER-SEO-1: the tab names the thread, then its forum once the forums have loaded. */}
      <title>{forumName === '' ? thread.title : `${thread.title} · ${forumName}`}</title>
      <div className="flex min-w-0 flex-col gap-6">
        <ThreadHeader thread={thread} path={path} firstNewPost={firstNewPost} />
        <ForumPostingHint forumSlug={thread.forumSlug} />
        {/* GAPS-9: the forum's rules thread, above every other thread of the forum. */}
        <ThreadRulesStrip rules={thread.rules} />
        <ThreadPosts read={read} threadNumber={threadNumber} firstNewPost={firstNewPost} />
        {/* Below the reply box, never between replies (S1-E12-01, Robert 17 Oct 2026). */}
        <PageAdSlot pageKey="thread" position={1} />
      </div>
      <div className="flex flex-col gap-5">
        <ThreadSidePanel thread={thread} />
        <ThreadModeration thread={thread} />
        {/* IDEAS-3b: the class's teacher sees who has replied; everyone else sees nothing. */}
        <ClassRepliesPanel threadId={thread.id} isInSpace={thread.space !== null} />
        <PageAdSlot pageKey="thread" position={2} isSpaceReserved={false} />
      </div>
    </div>
  );
}

/**
 * Renders the page.
 *
 * @returns the thread, a "not here" note with the way back, or a load error
 */
export function ThreadPage() {
  const { t } = useForumsTranslation();
  const { forumSlug = '', threadNumber: numberText = '' } = useParams();
  const [searchParams] = useSearchParams();
  const threadNumber = Number(numberText);
  const wantedPost = permalinkPost(searchParams.get('post'));
  const read = useForumThread(threadNumber, wantedPost);
  useScrollToPost(read.posts, wantedPost);
  // What is on screen counts as read (S1-E8-04): the highest post number shown.
  useMarkThreadRead(threadNumber, read.posts.at(-1)?.number ?? null);
  // GAPS-16d: one view for the thread's total, once per tab (nothing about the reader is kept).
  useRecordThreadView(threadNumber, read.thread != null);
  const movedTo = read.thread?.forumSlug;
  if (movedTo !== undefined && movedTo !== forumSlug) {
    // The thread lives in another forum (it was moved, or the address was typed): go there.
    return (
      <Navigate to={`/forums/${movedTo}/${threadNumber}?${searchParams.toString()}`} replace />
    );
  }
  return (
    <PageContainer className="flex flex-col gap-6 py-8">
      {read.loadFailed && <Notice tone="error">{t('thread.loadFailed')}</Notice>}
      {read.thread === null && <ThreadNotFound forumSlug={forumSlug} />}
      <ThreadContent read={read} threadNumber={threadNumber} />
    </PageContainer>
  );
}
