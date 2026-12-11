/**
 * ProfileBandActions: the right end of a profile's sky band (board C04, kit `.pacts2` and
 * `.plinks`; NEWLOOK-6): the one main button, then a row of small underlined words.
 *
 * For someone else's profile: Follow, or "✓ Following" (raspberry, the page's main button), then
 * Message (only when the database says this reader may write to them), Share, Report and Block,
 * with the safety hint for new members under them the first time (board A16, H6).
 * For one's own: "Edit profile" and Share. A reader who blocks this person sees Unblock instead,
 * with what blocking means. A visitor sees "Log in to follow" and Share.
 * Who uses it: ProfileBand. What it calls: FollowButton, ProfileShareButton, ReportButton,
 * BlockDialog and useBlock → set_block() for Unblock.
 */
import { useState } from 'react';
import { Link } from 'react-router';

import { Button } from '@/components/ui/Button';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { Notice } from '@/components/ui/Notice';
import { useSession } from '@/features/auth/hooks/useSession';
import { ReportButton } from '@/features/reporting/components/ReportButton';
import { HintSlot } from '@/features/tips/components/HintSlot';
import { errorShownByHook } from '@/lib/errorShownByHook';

import type { WriterProfile } from '../api/writerProfile';
import { useBlock } from '../hooks/useBlock';
import { usePeopleTranslation } from '../registerPeopleTranslations';

import { BlockDialog } from './BlockDialog';
import { FollowButton } from './FollowButton';
import { ProfileShareButton } from './ProfileShareButton';

/** A small underlined word in the band's own text colour (kit `.plinks a`). */
const bandLink = 'hit-target inline-flex h-6 items-center type-meta text-on-card underline';

/** "You block @inkwolf", what that means, and Unblock, in place of the buttons. */
function BlockedActions({ profile }: { profile: WriterProfile }) {
  const { t } = usePeopleTranslation();
  const block = useBlock();
  return (
    <div className="flex max-w-sm flex-col items-start gap-2 min-[1024px]:items-end">
      <h2 className="m-0 type-label font-semibold text-on-card">
        {t('profile.youBlockTitle', { handle: profile.handle })}
      </h2>
      <p className="m-0 type-meta text-on-card min-[1024px]:text-right">
        {t('profile.youBlockBody')}
      </p>
      {block.hasFailed && <Notice tone="error">{t('safety.unblockFailed')}</Notice>}
      <Button
        disabled={block.isSaving}
        onClick={() => void block.change(profile.handle, false).catch(errorShownByHook)}
      >
        {t('safety.unblock', { name: profile.displayName })}
      </Button>
    </div>
  );
}

/** Message, Report and Block: for a signed-in reader on someone else's profile. */
function OtherPersonLinks({ profile }: { profile: WriterProfile }) {
  const { t } = usePeopleTranslation();
  const [isBlockOpen, setIsBlockOpen] = useState(false);
  return (
    <>
      <ReportButton
        itemType="profile"
        itemReference={profile.handle}
        itemLabel={`@${profile.handle}`}
        look="onCard"
      />
      <Button
        id="profile-block-button"
        variant="text"
        className="hit-target h-6 type-meta font-normal text-on-card hover:text-on-card"
        aria-haspopup="dialog"
        aria-label={t('safety.block', { name: profile.displayName })}
        onClick={() => setIsBlockOpen(true)}
      >
        {t('safety.blockShort')}
      </Button>
      <BlockDialog
        isOpen={isBlockOpen}
        onClose={() => setIsBlockOpen(false)}
        handle={profile.handle}
      />
    </>
  );
}

/**
 * Renders the main button and the small words under it.
 *
 * @param props.profile - the profile on the page
 * @returns the actions
 */
export function ProfileBandActions({ profile }: { profile: WriterProfile }) {
  const { t } = usePeopleTranslation();
  const { userId } = useSession();
  if (profile.iBlocked) return <BlockedActions profile={profile} />;
  const canMessage = profile.canMessage === true && !profile.isMe;
  const isSomeoneElse = userId !== null && !profile.isMe;
  return (
    <div className="flex flex-col items-start gap-2 min-[1024px]:items-end">
      {profile.isMe ? (
        <Link to="/settings" className={buttonClassName({ variant: 'primary' })}>
          {t('profile.editProfile')}
        </Link>
      ) : (
        <FollowButton
          target={{ kind: 'writer', handle: profile.handle }}
          targetLabel={profile.displayName}
          showPlus
          isMain
        />
      )}
      <div className="flex flex-wrap items-center gap-4">
        {canMessage && (
          <Link
            to={`/inbox?show=messages&chat=${encodeURIComponent(profile.handle)}`}
            aria-label={t('profile.messageLabel', { name: profile.displayName })}
            className={bandLink}
          >
            {t('profile.message')}
          </Link>
        )}
        <ProfileShareButton handle={profile.handle} name={profile.displayName} isOnBand />
        {isSomeoneElse && <OtherPersonLinks profile={profile} />}
      </div>
      {/* Board A16, H6: the safety hint for new members, the first time on someone's profile. */}
      {isSomeoneElse && <HintSlot hintKey="profile_safety" controlId="profile-block-button" />}
      {profile.canMessage === false && !profile.isMe && (
        <p className="m-0 type-meta text-on-card">
          {t('profile.notTakingMessages', { name: profile.displayName })}
        </p>
      )}
    </div>
  );
}
