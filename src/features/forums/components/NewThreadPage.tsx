/**
 * NewThreadPage: start a thread in a forum or subforum, at /forums/:forumSlug/new, or at
 * /forums/new with the forum to pick first (bundle FORUMS-1, part b; S1-E8-02; BOOKS-7, board
 * F04, user story 7.4: "Opened from New thread on Together (the forum is picked here) or on a
 * forum (already picked)").
 *
 * Who shows it: the router; "New thread" on Together and on a forum link here.
 * What it shows: the forum and "New thread", a title field and the post editor, then "Post the thread". A
 * refusal is said in plain words under the field it is about, or above the buttons. On success
 * the reader lands on the new thread. Signed out, it says to log in; in a category it says to
 * pick one of its forums.
 * What it calls: useForumIndex (the forum and its path), NewThreadForm → start_forum_thread().
 * New look (NEWLOOK-9b, board F04): the breadcrumb (Together › the forum › New thread) and the
 * display title, the form straight on the page (no card, 720 px at most) and "Before you post" as
 * a box in the 400 px side column from 1200 px; below that the box follows the form.
 * A space's forum has no page here: /forums/space-<name>/new moves to the space's own
 * /spaces/<name>/new (FORUMS-2a, S1-E8-06). IDEAS-3f: "Discuss in the forums" in the chapter reader
 * opens this page with a passage in the router's state, which the post starts with
 * (IDEA-20261102-10).
 */
import { useState } from 'react';
import { Navigate, useLocation, useParams } from 'react-router';

import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { SignInRedirect } from '@/features/auth/components/SignInRedirect';
import { useSession } from '@/features/auth/hooks/useSession';
import { initialBodyFrom } from '@/features/sharing/lib/passageThread';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';

import type { ForumEntry } from '../api/forumIndex';
import { useForumIndex } from '../hooks/useForumIndex';
import { forumPath } from '../lib/forumTree';
import { newThreadForumOptions } from '../lib/newThreadForums';
import { spaceSlugOfForum } from '../lib/spaceForums';
import { useForumsTranslation } from '../registerForumsTranslations';

import { BeforeYouPost } from './BeforeYouPost';
import { ForumBreadcrumb } from './ForumBreadcrumb';
import { NewThreadForm } from './NewThreadForm';

/** What the form's part of the page needs. */
interface NewThreadBodyProps {
  entries: ForumEntry[];
  /** The forum picked now, or undefined while none is. */
  forum: ForumEntry | undefined;
  onPick: (forumSlug: string) => void;
}

/**
 * What goes beside "Before you post": the form, or why there is none.
 *
 * @returns the form, the log-in note or the category note
 */
function NewThreadBody({ entries, forum, onPick }: NewThreadBodyProps) {
  const { t } = useForumsTranslation();
  const { userId, isKnown } = useSession();
  // A passage sent from the chapter reader starts the post (IDEAS-3f).
  const initialBody = initialBodyFrom(useLocation().state);
  if (!isKnown) return <PagePlaceholder shape="text" isInsidePage />;
  // Logging in or joining first brings the visitor back to this same form (S1-E20-03).
  if (userId === null) return <SignInRedirect />;
  if (forum !== undefined && forum.level === 0) {
    return <Notice tone="info">{t('failures.category')}</Notice>;
  }
  const forumSlug = forum?.slug ?? '';
  // Cancel goes back to the forum, or to Together when the thread was started there.
  const cancelTo = forum === undefined ? '/forums' : `/forums/${forum.slug}`;
  const options = newThreadForumOptions(entries, t('newThread.pickForum'));
  return (
    <NewThreadForm
      // Another person gets a form of their own.
      key={userId}
      forumSlug={forumSlug}
      cancelTo={cancelTo}
      initialBody={initialBody}
      forumChoice={{ options, onChange: onPick }}
    />
  );
}

/**
 * The forum the address names and the one picked on the page.
 *
 * @returns the index, the picked forum, whether the address names no forum, and the picker
 */
function useNewThreadForum() {
  // /forums/new (from Together) has no forum yet; /forums/:forumSlug/new starts with it picked.
  const { forumSlug = '' } = useParams();
  const [pickedSlug, setPickedSlug] = useState(forumSlug);
  const { entries, loadFailed } = useForumIndex();
  const index = entries ?? [];
  return {
    entries,
    loadFailed,
    forum: forumPath(index, pickedSlug).at(-1),
    // The breadcrumb follows the forum picked on the page (Together › the forum › New thread).
    path: forumPath(index, pickedSlug),
    isMissing: entries !== null && forumSlug !== '' && forumPath(index, forumSlug).length === 0,
    spaceSlug: spaceSlugOfForum(forumSlug),
    pick: setPickedSlug,
  };
}

/**
 * Renders the page.
 *
 * @returns the heading, the form and the reminder, or a "not found" note
 */
export function NewThreadPage() {
  const { t } = useForumsTranslation();
  const { entries, loadFailed, forum, path, isMissing, spaceSlug, pick } = useNewThreadForum();
  if (spaceSlug !== null) return <Navigate to={`/spaces/${spaceSlug}/new`} replace />;
  return (
    <PageContainer className="flex flex-col gap-6 pt-10 pb-12">
      {loadFailed && <Notice tone="error">{t('loadFailed')}</Notice>}
      {isMissing && <h1 className="m-0 type-title font-bold">{t('forum.notFound')}</h1>}
      {entries !== null && !isMissing && (
        <>
          {/* Board F04 (NEWLOOK-9b): the form in the main column, "Before you post" in the
              400 px side column from 1200 px; below that it follows the form. */}
          <div className="grid items-start gap-12 min-[1200px]:grid-cols-[minmax(0,1fr)_400px]">
            <div className="flex min-w-0 flex-col gap-8">
              <header className="flex flex-col gap-3">
                <ForumBreadcrumb path={path} current={t('newThread.heading')} />
                <h1 className="m-0 type-display">{t('newThread.heading')}</h1>
              </header>
              <section
                aria-label={t('newThread.eyebrow')}
                className="flex max-w-[720px] min-w-0 flex-col gap-6"
              >
                <NewThreadBody entries={entries} forum={forum} onPick={pick} />
              </section>
            </div>
            <BeforeYouPost />
          </div>
        </>
      )}
    </PageContainer>
  );
}
