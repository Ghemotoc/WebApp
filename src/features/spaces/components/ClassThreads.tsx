/**
 * ClassThreads: the threads on a class page (bundle BOOKS-8; board G03-Class, user story 8.3).
 *
 * Who shows it: ClassSpaceContent, for a viewer who may read the class.
 * What it shows (board G03): "Threads" with "New thread" beside it for a member who may post,
 * then the forum's own rows (board F03: the starter's circle, replies and new posts at the right,
 * pinned threads first on the Isabelline box) and "Show more threads" beside "4 of 31 threads"
 * (NEWLOOK-10, ThreadListMore).
 * Homework carries its due moment (MUST-1d), so the old "Assignments" card is no longer needed.
 * What it calls: useThreadList → forum_thread_list(); useClassAssignments →
 * class_space_assignments() for the due moments; ClassThreadRow.
 */
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { Notice } from '@/components/ui/Notice';
import { ThreadListMore } from '@/features/forums/components/ThreadListMore';
import { useThreadList } from '@/features/forums/hooks/useForumThreads';

import type { Space } from '../api/spaces';
import { useClassAssignments } from '../hooks/useClassAssignments';
import { useSpacesTranslation } from '../registerSpacesTranslations';

import { ClassThreadRow } from './ClassThreadRow';

/**
 * The due moment of each open homework, by thread number.
 *
 * @param slug - the class's address
 * @returns a map from thread number to its due moment
 */
function useDueMoments(slug: string): Map<number, string> {
  const assignments = useClassAssignments(slug).data ?? [];
  return new Map(assignments.map((assignment) => [assignment.number, assignment.dueAt]));
}

/**
 * "Threads" with "New thread" beside it for a member who may post.
 *
 * @param props.space - the class space
 * @returns the heading row
 */
function ThreadsHeading({ space }: { space: Space }) {
  const { t } = useSpacesTranslation();
  // The teacher's New thread sits under the class's name instead (board G08, BOOKS-8b).
  const isTeacher = space.viewer.membership === 'owner';
  const canStart = space.viewer.canPost && !space.isLocked && !isTeacher;
  return (
    <div className="flex flex-wrap items-center justify-between gap-3">
      <h2 id="class-threads-heading" className="m-0 type-heading text-ink-heading">
        {t('classPage.threads')}
      </h2>
      {canStart && (
        <Link
          to={`/spaces/${space.slug}/new`}
          className={buttonClassName({ variant: 'secondary', size: 'small' })}
        >
          <ActionIcon name="plus" />
          {t('classPage.newThread')}
        </Link>
      )}
    </div>
  );
}

/**
 * Renders the threads.
 *
 * @param props.space - the class space
 * @returns the section
 */
export function ClassThreads({ space }: { space: Space }) {
  const { t } = useSpacesTranslation();
  const list = useThreadList(space.forumSlug);
  const dueMoments = useDueMoments(space.slug);
  const threads = list.threads ?? [];
  return (
    <section aria-labelledby="class-threads-heading" className="flex flex-col gap-4">
      <ThreadsHeading space={space} />
      {list.loadFailed && <Notice tone="error">{t('classPage.threadsFailed')}</Notice>}
      {list.threads !== null && threads.length === 0 && (
        <p className="m-0 type-body text-ink-muted">{t('classPage.noThreads')}</p>
      )}
      {threads.length > 0 && (
        <>
          <ul
            className="m-0 flex list-none flex-col border-t border-hairline p-0"
            aria-label={t('classPage.threads')}
          >
            {threads.map((thread) => (
              <ClassThreadRow
                key={thread.number}
                forumSlug={space.forumSlug}
                thread={thread}
                dueAt={dueMoments.get(thread.number) ?? null}
              />
            ))}
          </ul>
          <ThreadListMore
            shown={threads.length}
            total={Math.max(list.total, threads.length)}
            hasMore={list.hasMore}
            isLoadingMore={list.isLoadingMore}
            onShowMore={list.showMore}
          />
        </>
      )}
    </section>
  );
}
