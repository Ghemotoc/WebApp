/**
 * SpaceJoinActions: the space header's row of buttons and the line under it (bundle FORUMS-2,
 * part a; S1-E8-06 criteria 3 and 4; redrawn for board F08 of the website new look, NEWLOOK-9b).
 *
 * The row, left to right: "New thread" (the main button) for anyone who may post; then the
 * membership button: a pressed quiet "Joined" for a member or moderator, which asks before
 * leaving (SpaceLeaveDialog); "Take back request" for a pending request; "Join space" (the main
 * button when the reader can't post yet) for someone who may join; then whatever the header adds
 * (Share, Report, the moderators' links). Signed out, the row is one "Get in to join" link.
 * The line under it says what happens (the database's answer, space_viewer_json()): the owner,
 * "You run this space"; a member, "You're a member of this space"; and so on. It is a polite live
 * region, so a screen reader hears the change after a click. In a space that approves each
 * request, "Join space" opens a short note to send with it (SpaceJoinRequestForm; IDEAS-3d).
 * Who shows it: SpaceHeaderCard. What it calls: useMembership → join_space(), leave_space();
 * SpaceLeaveDialog.
 */
import { useState, type ReactNode } from 'react';
import { Link } from 'react-router';

import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { Notice } from '@/components/ui/Notice';
import { useSession } from '@/features/auth/hooks/useSession';
import { nameOf } from '@/features/forums/lib/forumPeople';

import type { Space } from '../api/spaces';
import { useMembership } from '../hooks/useSpaces';
import { spaceFailureText } from '../lib/spaceFailures';
import { useSpacesTranslation } from '../registerSpacesTranslations';

import { SpaceJoinRequestForm } from './SpaceJoinRequestForm';
import { SpaceLeaveDialog } from './SpaceLeaveDialog';
import { errorShownByHook } from '@/lib/errorShownByHook';

/**
 * The line under the buttons, for a signed-in reader.
 *
 * @param space - the space
 * @returns the translation key under "join"
 */
function noteKeyFor(space: Space): string {
  const viewer = space.viewer;
  if (viewer.membership === 'owner') return 'join.noteOwner';
  if (viewer.membership === 'member') return 'join.noteMember';
  // A moderator is a member too (S1-E8-07), and can leave like one.
  if (viewer.membership === 'moderator') return 'join.noteModerator';
  if (viewer.membership === 'pending') return 'join.notePending';
  if (viewer.canJoin) return space.joining === 'open' ? 'join.noteOpen' : 'join.noteApprove';
  // The age group is left out for readers outside it, so a missing one means another group.
  if (space.ageGroup === null) return 'join.noteOtherGroup';
  return 'join.noteNotActive';
}

/**
 * The membership button: Joined (asks before leaving), Take back request, or Join space.
 *
 * @param props.space - the space
 * @param props.membership - the join and leave actions
 * @returns the button, or nothing for the owner and for someone who may not join
 */
function MembershipButton({
  space,
  membership,
}: {
  space: Space;
  membership: ReturnType<typeof useMembership>;
}) {
  const { t } = useSpacesTranslation();
  const [isLeaveOpen, setIsLeaveOpen] = useState(false);
  const viewer = space.viewer;
  // A moderator is a member too (S1-E8-07), and can leave like one.
  if (viewer.membership === 'member' || viewer.membership === 'moderator') {
    return (
      <>
        <Button
          variant="secondary"
          aria-pressed="true"
          aria-haspopup="dialog"
          onClick={() => setIsLeaveOpen(true)}
        >
          {t('join.joined')}
        </Button>
        <SpaceLeaveDialog
          space={space}
          isOpen={isLeaveOpen}
          onClose={() => setIsLeaveOpen(false)}
          onLeave={() => void membership.leave().catch(errorShownByHook)}
          isLeaving={membership.isRunning}
        />
      </>
    );
  }
  if (viewer.membership === 'pending') {
    return (
      <Button
        variant="secondary"
        onClick={() => void membership.leave().catch(errorShownByHook)}
        disabled={membership.isRunning}
      >
        {t('join.cancelRequest')}
      </Button>
    );
  }
  if (!viewer.canJoin) return null;
  if (space.joining === 'approve') return <SpaceJoinRequestForm membership={membership} />;
  return (
    <Button
      variant={viewer.canPost ? 'secondary' : undefined}
      onClick={() => void membership.join().catch(errorShownByHook)}
      disabled={membership.isRunning}
    >
      {t('join.join')}
    </Button>
  );
}

/**
 * Renders the row and the line under it.
 *
 * @param props.space - the space
 * @param props.extras - what follows the membership button (Share, Report, the moderators' links)
 * @returns the buttons, the line and any failure
 */
export function SpaceJoinActions({ space, extras }: { space: Space; extras?: ReactNode }) {
  const { t } = useSpacesTranslation();
  const { userId, isKnown } = useSession();
  const membership = useMembership(space.slug);
  if (!isKnown) return null;
  if (userId === null)
    return (
      <ButtonRow>
        <Link to="/sign-in" className={buttonClassName()}>
          {t('join.logIn')}
        </Link>
        {extras}
      </ButtonRow>
    );
  const owner = nameOf(space.owner, t('row.ownerDeleted'));
  return (
    <div className="flex flex-col gap-3">
      <ButtonRow>
        {space.viewer.canPost && (
          <Link to={`/spaces/${space.slug}/new`} className={buttonClassName()}>
            {t('newThread.heading')}
          </Link>
        )}
        <MembershipButton space={space} membership={membership} />
        {extras}
      </ButtonRow>
      <p aria-live="polite" className="m-0 type-meta text-ink-muted">
        {t(noteKeyFor(space), { owner })}
      </p>
      {membership.failure !== null && (
        <Notice tone="error">{t(...spaceFailureText(membership.failure))}</Notice>
      )}
    </div>
  );
}
