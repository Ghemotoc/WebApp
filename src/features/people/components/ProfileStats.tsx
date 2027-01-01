/**
 * ProfileStats: "In numbers", at the top of the profile's side column (story S1-E5-05,
 * S1-E6-05; board C04, kit `.nums`; NEWLOOK-6): chapters published, reads, followers and how
 * many accounts the person follows. Readers see each number from the first one on; the owner sees
 * them exactly, zero included (S1-E20-02).
 *
 * Board values: the heading in the h2 type; four numbers two by two, each on a hairline with its
 * label above (13 px, the meta colour) and the number in Inter 600 at the title size; then the
 * note that followers are counted publicly and only the owner sees who they are (Q50; on one's
 * own profile with "See who follows you"). A description list, so each number is read with its
 * label.
 * Who uses it: WriterProfilePage. The follower count comes from useFollow (the same answer the
 * Follow button uses), so following updates it at once; Following comes from
 * useProfileActivity → profile_activity(), and is left out while that can't be read.
 */
import { hasSome } from '@/lib/publicCounts';

import { usePeopleTranslation } from '../registerPeopleTranslations';

import type { WriterProfile } from '../api/writerProfile';
import { useFollow } from '../hooks/useFollow';
import { useProfileActivity } from '../hooks/useProfileActivity';
import { formatStatNumber } from '../lib/formatting';

import { ProfileFollowersNote } from './ProfileFollowersNote';

/**
 * One label and its number, on a hairline (kit `.nums > div`).
 *
 * @returns the pair, or nothing for a zero that readers don't need
 */
function Stat({ count, label, isOwner }: { count: number; label: string; isOwner: boolean }) {
  const { i18n } = usePeopleTranslation();
  if (!isOwner && !hasSome(count)) return null;
  return (
    <div className="flex flex-col gap-1 border-t border-hairline py-3">
      <dt className="type-meta text-ink-muted">{label}</dt>
      <dd className="m-0 font-body type-title font-semibold text-ink-heading">
        {formatStatNumber(count, i18n.language)}
      </dd>
    </div>
  );
}

/**
 * Renders "In numbers".
 *
 * @param props.profile - the profile on the page
 * @returns the section, or nothing while there is no number to show a reader
 */
export function ProfileStats({ profile }: { profile: WriterProfile }) {
  const { t } = usePeopleTranslation();
  const follow = useFollow({ kind: 'writer', handle: profile.handle });
  const activity = useProfileActivity(profile.handle).data ?? null;
  const followerCount = follow.state?.followerCount ?? 0;
  const { chapters, reads } = profile.counts;
  const isOwner = profile.isMe;
  // A new member's page has no numbers yet, so readers see no empty "In numbers".
  const hasNumbers = [chapters, reads, followerCount, activity?.following].some(hasSome);
  if (!isOwner && !hasNumbers) return null;
  return (
    <section aria-labelledby="profile-numbers-heading" className="flex flex-col gap-4">
      <h2 id="profile-numbers-heading" className="m-0 type-h2 text-ink-heading">
        {t('numbers.heading')}
      </h2>
      <dl className="m-0 grid grid-cols-2 gap-x-6">
        <Stat
          count={chapters}
          label={t('profile.chapters', { count: chapters })}
          isOwner={isOwner}
        />
        <Stat count={reads} label={t('profile.reads', { count: reads })} isOwner={isOwner} />
        <Stat
          count={followerCount}
          label={t('profile.followers', { count: followerCount })}
          isOwner={isOwner}
        />
        {activity !== null && (
          <Stat count={activity.following} label={t('profile.following')} isOwner={isOwner} />
        )}
      </dl>
      <ProfileFollowersNote profile={profile} />
    </section>
  );
}
