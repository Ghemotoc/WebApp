/**
 * ClassSpaceContent: a class space's page, once it has loaded (bundle BOOKS-8; board G03-Class,
 * user story 8.3).
 *
 * Who shows it: SpacePage, when the space is a class (an open space keeps its own layout).
 * What it shows (board G03; NEWLOOK-10): in the left column the breadcrumb, the header
 * (ClassSpaceHeader), the sections ("Class", "Stories 6"), the competition panel, the threads and
 * the Winner card; in the 400 px side column from 1200 px the class points box and the stories
 * shared with the class. Tablets and phones read one column in the order the story gives:
 * competition, points, threads, Winner, stories. A class space never has an ad, a sponsored item
 * or a sponsor credit (Q70).
 * A member still waiting for their account reads only the header and why they wait; a locked
 * class says so above the threads.
 * The teacher's page (BOOKS-8 part 8b; board G08-ClassTeacher, user story 8.8) has five sections
 * in the tabs, the competition, the threads and the Winner card on the left, and "This week"
 * (totals for the whole class) in the side column; on tablets and phones This week comes after
 * the competition. Right after "Create the class" the class's first code and link sit at the top
 * (board G07, user story 8.7). "How a class space starts" moved to class settings.
 * What it calls: ClassSpaceHeader, ClassSectionTabs, ClassCompetitionCard, ClassPointsCard,
 * ClassWeekCard, ClassThreads, ClassLatestWinner, ClassSharedStories, NewClassInviteCode,
 * SpaceHandoverOffer, SpaceWelcomeNote.
 */
import { useState } from 'react';
import { useLocation } from 'react-router';

import { Notice } from '@/components/ui/Notice';
import { ClassCompetitionCard } from '@/features/class-competitions/components/ClassCompetitionCard';
import { ClassLatestWinner } from '@/features/class-competitions/components/ClassLatestWinner';
import { ClassPointsCard } from '@/features/class-points/components/ClassPointsCard';
import { ClassWeekCard } from '@/features/class-points/components/ClassWeekCard';
import { nameOf } from '@/features/forums/lib/forumPeople';

import type { NewClassInvite } from '../api/classSpaces';
import type { Space } from '../api/spaces';
import { useSpacesTranslation } from '../registerSpacesTranslations';

import { ClassSectionTabs } from './ClassSectionTabs';
import { ClassSharedStories } from './ClassSharedStories';
import { ClassSpaceHeader } from './ClassSpaceHeader';
import { ClassThreads } from './ClassThreads';
import { NewClassInviteCode } from './NewClassInviteCode';
import { SpaceBreadcrumb } from './SpaceBreadcrumb';
import { SpaceHandoverOffer } from './SpaceHandoverOffer';
import { SpaceWelcomeNote } from './SpaceWelcomeNote';
import { useFooterPageValues } from '@/app/shell/useFooterPageValues';

/**
 * Why the reader can't read the class yet, or nothing when they can.
 *
 * @returns the note
 */
function ReadingNote({ space }: { space: Space }) {
  const { t } = useSpacesTranslation();
  if (space.viewer.waitsForAccount) {
    return <Notice tone="info">{t('threads.waitsForAccount')}</Notice>;
  }
  return <Notice tone="info">{t('threads.readLocked')}</Notice>;
}

/**
 * The left column's first part: the handover offer, the welcome note and the lock note.
 *
 * @returns the notes that apply
 */
function ClassNotes({ space }: { space: Space }) {
  const { t } = useSpacesTranslation();
  return (
    <>
      <SpaceHandoverOffer space={space} />
      <SpaceWelcomeNote space={space} />
      {space.isLocked && (
        <Notice
          tone="info"
          title={t(space.isArchived ? 'classSpace.archivedTitle' : 'classSpace.lockedTitle')}
        >
          {t('classSpace.lockedText')}
        </Notice>
      )}
    </>
  );
}

/**
 * The first code, when the teacher arrives straight from "Create the class" (board G07). The
 * code is shown this once, as everywhere: only its hash is kept.
 *
 * @param props.space - the new class
 * @returns the code and link, or nothing
 */
function FirstClassCode({ space }: { space: Space }) {
  const { t } = useSpacesTranslation();
  const location = useLocation();
  const state: unknown = location.state;
  const passed =
    state !== null && typeof state === 'object' && 'newInvite' in state
      ? (state.newInvite as NewClassInvite | null)
      : null;
  const [invite, setInvite] = useState(passed);
  if (invite === null) return null;
  return (
    <section aria-labelledby="class-first-code" className="flex flex-col gap-3">
      <h2 id="class-first-code" className="m-0 type-heading">
        {t('classPage.newCodeTitle')}
      </h2>
      <p className="m-0 max-w-[34em] type-body text-ink-muted">{t('classPage.newCodeIntro')}</p>
      <NewClassInviteCode
        invite={invite}
        className={space.name}
        onDismiss={() => setInvite(null)}
      />
    </section>
  );
}

/** The grid both views share: one column, then the left column and the 400 px side column. */
const columnsClasses =
  'grid grid-cols-1 gap-12 min-[1200px]:grid-cols-[minmax(0,1fr)_400px] min-[1200px]:grid-rows-[auto_auto_auto_auto_1fr] min-[1200px]:items-start';

/** The side column: dissolved into the one column below 1200 px, a stack beside it above. */
const sideClasses =
  'contents min-[1200px]:col-start-2 min-[1200px]:row-span-5 min-[1200px]:row-start-1 min-[1200px]:flex min-[1200px]:min-w-0 min-[1200px]:flex-col min-[1200px]:gap-5';

/**
 * The left column's top: the breadcrumb, the teacher's first code, the header and the sections
 * (boards G03 and G08 put them in the left column, beside the side column).
 *
 * @returns the top of the page
 */
function ClassTop({ space }: { space: Space }) {
  const isTeacher = space.viewer.membership === 'owner';
  return (
    <div className="order-1 flex min-w-0 flex-col gap-4 min-[1200px]:col-start-1 min-[1200px]:row-start-1">
      <SpaceBreadcrumb current={space.name} />
      {isTeacher && <FirstClassCode space={space} />}
      <ClassSpaceHeader space={space} />
      {space.viewer.canRead && (
        <div className="pt-2">
          <ClassSectionTabs slug={space.slug} isTeacher={isTeacher} />
        </div>
      )}
    </div>
  );
}

/**
 * The columns (boards G03 and G08, NEWLOOK-10): the header, the competition, the threads and the
 * Winner card on the left; the side column at the right from 1200 px, 400 px wide and 48 px
 * away, as on every new-look page with one (the pupil's class points and the stories shared with
 * the class; the teacher's This week). A last flexible row takes any height the side column has
 * over the left, so the left parts keep their gaps. Below 1200 px the side column dissolves
 * (display: contents) and order puts everything in one column: competition, points, threads,
 * Winner, stories (user stories 8.3 and 8.8).
 *
 * @returns the grid
 */
function ClassColumns({ space }: { space: Space }) {
  const { t } = useSpacesTranslation();
  const isTeacher = space.viewer.membership === 'owner';
  const teacherName = nameOf(space.owner, t('row.ownerDeleted'));
  return (
    <div className={columnsClasses}>
      <ClassTop space={space} />
      <div className="order-2 flex min-w-0 flex-col gap-12 empty:hidden min-[1200px]:col-start-1 min-[1200px]:row-start-2">
        <ClassNotes space={space} />
        <ClassCompetitionCard
          slug={space.slug}
          teacherName={teacherName}
          pupilCount={isTeacher ? Math.max(space.memberCount - 1, 0) : undefined}
        />
      </div>
      <aside
        aria-label={t(isTeacher ? 'classPage.sideLabelTeacher' : 'classPage.sideLabel')}
        className={sideClasses}
      >
        <div className="order-3 min-w-0 empty:hidden">
          {isTeacher ? <ClassWeekCard slug={space.slug} /> : <ClassPointsCard slug={space.slug} />}
        </div>
        {!isTeacher && (
          <div className="order-6 min-w-0 empty:hidden">
            <ClassSharedStories slug={space.slug} />
          </div>
        )}
      </aside>
      <div className="order-4 min-w-0 min-[1200px]:col-start-1 min-[1200px]:row-start-3">
        <ClassThreads space={space} />
      </div>
      <div className="order-5 flex min-w-0 flex-col gap-12 empty:hidden min-[1200px]:col-start-1 min-[1200px]:row-start-4">
        <ClassLatestWinner slug={space.slug} />
      </div>
    </div>
  );
}

/**
 * A member who can't read the class yet: the top of the page and why they wait.
 *
 * @returns the left column's top and the note
 */
function ClassWaiting({ space }: { space: Space }) {
  return (
    <div className="flex max-w-[860px] flex-col gap-12">
      <ClassTop space={space} />
      <ReadingNote space={space} />
    </div>
  );
}

/**
 * Renders the page's content.
 *
 * @param props.space - the class space
 * @returns the columns, or the top of the page and why the reader waits
 */
export function ClassSpaceContent({ space }: { space: Space }) {
  // FOOTER-SEO-1: a class space's footer has its own summary; the address alone reads as a space.
  useFooterPageValues({}, 'classSpace');
  if (!space.viewer.canRead) return <ClassWaiting space={space} />;
  return <ClassColumns space={space} />;
}
