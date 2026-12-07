/**
 * ProfileStats: "In numbers", at the top of the profile's side column (story S1-E5-05,
 * S1-E6-05; board C04, kit `.nums`; NEWLOOK-6): chapters published, reads, followers and how
 * many accounts the person follows.
 *
 * Board values: the heading in the h2 type; four numbers two by two, each on a hairline with its
 * label above (13 px, the meta colour) and the number in Inter 600 at the title size; then the
 * note that followers are counted publicly and only the owner sees who they are (Q50; on one's
 * own profile with "See who follows you"). A description list, so each number is read with its
 * label.
 * Who uses it: WriterProfilePage. The follower count comes from useFollow (the same answer the
 * Follow button uses), so following updates it at once; Following comes from
 * useProfileActivity → profile_activity(), and is left out while that can't be read. */
import { usePeopleTranslation } from '../registerPeopleTranslations';

import type { WriterProfile } from '../api/writerProfile';
import { useFollow } from '../hooks/useFollow';
import { useProfileActivity } from '../hooks/useProfileActivity';
import { formatStatNumber } from '../lib/formatting';

import { ProfileFollowersNote } from './ProfileFollowersNote';

/** One label and its number, on a hairline (kit `.nums > div`). */
function Stat({ value, label }: { value: string; label: string }) {
  return (
    <div className="flex flex-col gap-1 border-t border-hairline py-3">
      <dt className="type-meta text-ink-muted">{label}</dt>
      <dd className="m-0 font-body type-title font-semibold text-ink-heading">{value}</dd>
    </div>
  );
}

/**
 * Renders "In numbers".
 *
 * @param props.profile - the profile on the page
 * @returns the section
 */
export function ProfileStats({ profile }: { profile: WriterProfile }) {
  const { t, i18n } = usePeopleTranslation();
  const follow = useFollow({ kind: 'writer', handle: profile.handle });
  const activity = useProfileActivity(profile.handle).data ?? null;
  const followerCount = follow.state?.followerCount ?? 0;
  const format = (count: number) => formatStatNumber(count, i18n.language);
  return (
    <section aria-labelledby="profile-numbers-heading" className="flex flex-col gap-4">
      <h2 id="profile-numbers-heading" className="m-0 type-h2 text-ink-heading">
        {t('numbers.heading')}
      </h2>
      <dl className="m-0 grid grid-cols-2 gap-x-6">
        <Stat
          value={format(profile.counts.chapters)}
          label={t('profile.chapters', { count: profile.counts.chapters })}
        />
        <Stat
          value={format(profile.counts.reads)}
          label={t('profile.reads', { count: profile.counts.reads })}
        />
        <Stat
          value={format(followerCount)}
          label={t('profile.followers', { count: followerCount })}
        />
        {activity !== null && (
          <Stat value={format(activity.following)} label={t('profile.following')} />
        )}
      </dl>
      <ProfileFollowersNote profile={profile} />
    </section>
  );
}
