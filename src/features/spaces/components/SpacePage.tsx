/**
 * SpacePage: one space, at /spaces/:spaceSlug (bundle FORUMS-2, part a; story S1-E8-06;
 * design/boards/Space.dc.html).
 *
 * Who shows it: the router; every space row, the forum index's Spaces card and a space thread's
 * breadcrumb link here. Anyone can read a space the database lets them see.
 * What it shows, as on board F08 (NEWLOOK-9b): the breadcrumb and the header (SpaceHeaderCard,
 * which holds "New thread" and "Joined"), the space's threads (the forums' ThreadList on the
 * space's own forum, without its own start link), and beside them the owner's requests (owner
 * only), the rules, who runs it and the box ad. Where only members may read, a
 * reader outside it sees a note instead of the threads (criterion 5).
 * Moderators (part b, S1-E8-07) show in "Who runs it", and the requests card shows for anyone
 * holding the members power. In a class space (bundle CLASSES, part a; S1-E8-11), a member whose
 * account isn't fully active yet (a student waiting for a parent's consent) is told why they
 * can't read, and there are no join requests: students join with the teacher's code. Since
 * BOOKS-8 a class space has its own page, ClassSpaceContent (board G03). The owner's welcome note shows at the top for a
 * new member until "Got it" (SpaceWelcomeNote; bundle 14d IDEAS-3, part d). Above it, the
 * moderator the owner offered the space to sees the offer with Accept and Decline
 * (SpaceHandoverOffer, part e). Share and Report stay buttons in the header until the More menu
 * (docs/board-fixes.md).
 * What it calls: useSpace → space_page().
 */
import { useParams } from 'react-router';

import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { brand } from '@/config/brand';
import { ThreadList } from '@/features/forums/components/ThreadList';
import { PageAdSlot } from '@/features/ads/components/PageAdSlot';

import type { Space } from '../api/spaces';
import { useSpace } from '../hooks/useSpaces';
import { useSpacesTranslation } from '../registerSpacesTranslations';

import { ClassSpaceContent } from './ClassSpaceContent';
import { SpaceBreadcrumb } from './SpaceBreadcrumb';
import { SpaceHeaderCard } from './SpaceHeaderCard';
import { SpaceModeratorInviteNote } from './SpaceModeratorInviteNote';
import { SpaceNotFound } from './SpaceNotFound';
import { SpaceRequestsCard } from './SpaceRequestsCard';
import { SpaceRulesCard } from './SpaceRulesCard';
import { SpaceRunsCard } from './SpaceRunsCard';
import { SpaceHandoverOffer } from './SpaceHandoverOffer';
import { SpaceWelcomeNote } from './SpaceWelcomeNote';

/**
 * The line under "Threads" for a reader who can't post (members-only posting, criterion 4).
 *
 * @param space - the space
 * @returns the line's key, or null when the reader may post or the space takes anyone's posts
 */
function postingNoteKey(space: Space): string | null {
  // A locked class has its own note above the threads.
  if (space.viewer.canPost || space.posting === 'anyone' || space.isLocked) return null;
  return space.joining === 'approve' ? 'threads.membersOnlyApprove' : 'threads.membersOnly';
}

/**
 * The threads, or why the reader can't read them.
 *
 * @returns the thread list or a note
 */
function SpaceThreads({ space }: { space: Space }) {
  const { t } = useSpacesTranslation();
  if (space.viewer.waitsForAccount) {
    return <Notice tone="info">{t('threads.waitsForAccount')}</Notice>;
  }
  if (!space.viewer.canRead) return <Notice tone="info">{t('threads.readLocked')}</Notice>;
  const noteKey = postingNoteKey(space);
  return (
    <ThreadList
      forumSlug={space.forumSlug}
      note={noteKey === null ? undefined : t(noteKey)}
      canStart={false}
    />
  );
}

/**
 * The space, once it has loaded (board F08): the header and threads on the left, the side
 * column on the right from 1200 px (400 px wide, 48 px apart, as every new-look page with a side
 * column), stacked below on smaller screens.
 *
 * @returns the two columns
 */
function SpaceContent({ space }: { space: Space }) {
  const { t } = useSpacesTranslation();
  return (
    <div className="grid items-start gap-12 min-[1200px]:grid-cols-[minmax(0,1fr)_400px]">
      <div className="flex min-w-0 flex-col gap-10">
        <div className="flex flex-col gap-4">
          <SpaceBreadcrumb current={space.name} />
          <SpaceHeaderCard space={space} />
        </div>
        <SpaceHandoverOffer space={space} />
        <SpaceModeratorInviteNote space={space} />
        <SpaceWelcomeNote space={space} />
        {space.isLocked && (
          <Notice
            tone="info"
            title={t(space.isArchived ? 'classSpace.archivedTitle' : 'classSpace.lockedTitle')}
          >
            {t('classSpace.lockedText')}
          </Notice>
        )}
        <SpaceThreads space={space} />
      </div>
      <aside className="flex min-w-0 flex-col gap-5" aria-label={t('rules.title')}>
        {space.joining === 'approve' && space.kind === 'open' && (
          <SpaceRequestsCard space={space} />
        )}
        <SpaceRulesCard space={space} />
        <SpaceRunsCard space={space} />
        {/* A public space's box ad at the foot of the side column (board F08); a class space
            never has one (Q70; the server agrees). */}
        <PageAdSlot
          pageKey="space"
          position={1}
          context={{ spaceSlug: space.slug }}
          isSpaceReserved={false}
        />
      </aside>
    </div>
  );
}

/**
 * A class space has its own page (board G03, BOOKS-8); every other space keeps this one. Both name
 * the space in the browser tab (FOOTER-SEO-1).
 *
 * @returns the class's content or the space's
 */
function SpaceOrClass({ space }: { space: Space }) {
  return (
    <>
      <title>{`${space.name} · ${brand.productName}`}</title>
      {space.kind === 'class' ? (
        <ClassSpaceContent space={space} />
      ) : (
        <SpaceContent space={space} />
      )}
    </>
  );
}

/**
 * Renders the page.
 *
 * @returns the space, a "not here" note, or a load error
 */
export function SpacePage() {
  const { t } = useSpacesTranslation();
  const { spaceSlug = '' } = useParams();
  const read = useSpace(spaceSlug);
  return (
    <PageContainer className="flex flex-col gap-6 pt-10 pb-12">
      {read.isError && <Notice tone="error">{t('space.loadFailed')}</Notice>}
      {read.data === null && <SpaceNotFound />}
      {read.data !== undefined && read.data !== null && <SpaceOrClass space={read.data} />}
    </PageContainer>
  );
}
