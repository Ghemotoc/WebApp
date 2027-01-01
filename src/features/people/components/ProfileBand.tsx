/**
 * ProfileBand: the top of a member's profile, a sky band across the page (board C04, kit
 * `.pband2`; NEWLOOK-6; the profile's Stories and Lists tabs, C05 and C06, share it).
 *
 * As drawn: the 144 px initial (or the member's picture) on the left; then a row of marks (the
 * writing rank, Founding member, the Teacher badge, and "Online · joined May 2026 · inkwolf.ro");
 * the name at the display size; the headline (or the bio) in the lead type; and the numbers in
 * bold ("1,284 followers · 7 stories · 43 chapters"). The actions sit at the right
 * (ProfileBandActions). A limited profile says only that its owner shares the rest with fewer
 * people. Everything on the band takes the card's own text colour (Revolver by day).
 * Who uses it: WriterProfilePage, ProfileStoriesPage and ProfileBookshelvesPage. What it calls:
 * ProfileAvatar, useProfileRank for the rank mark, the badges, useOnlineHandles, useFollow for the followers
 * count and ProfileBandActions.
 */
import { useTranslation } from 'react-i18next';

import { PageContainer } from '@/components/ui/PageContainer';
import { useProfileRank } from '@/features/forums/hooks/useWriterRank';
import { useForumsTranslation } from '@/features/forums/registerForumsTranslations';
import { useOnlineHandles } from '@/features/privacy/hooks/useOnlineStatus';
import { TeacherBadgePill } from '@/features/teacher-badge/components/TeacherBadgePill';
import { hasSome } from '@/lib/publicCounts';

import type { WriterProfile } from '../api/writerProfile';
import { useFollow } from '../hooks/useFollow';
import { formatJoinedMonth } from '../lib/formatting';
import { websiteHost } from '../lib/websiteHost';
import { usePeopleTranslation } from '../registerPeopleTranslations';

import { ProfileAvatar } from './ProfileAvatar';
import { ProfileBandActions } from './ProfileBandActions';

/** "Online · joined May 2026 · inkwolf.ro": the meta words after the marks. */
function PresenceLine({ profile }: { profile: WriterProfile }) {
  const { t, i18n } = usePeopleTranslation();
  const online = useOnlineHandles(profile.isMe ? [] : [profile.handle]);
  const isOnline = online.has(profile.handle.toLowerCase());
  const joined =
    profile.joinedAt === null
      ? null
      : t('band.joined', { date: formatJoinedMonth(profile.joinedAt, i18n.language) });
  return (
    <span className="type-meta text-on-card">
      {isOnline && <b className="font-semibold">{t('band.online')}</b>}
      {isOnline && joined !== null && ' · '}
      {joined}
      {profile.websiteUrl !== null && (
        <>
          {' · '}
          <a
            href={profile.websiteUrl}
            target="_blank"
            rel="nofollow ugc noopener noreferrer"
            className="font-semibold text-on-card underline"
          >
            {websiteHost(profile.websiteUrl)}
            <span className="sr-only"> {t('profile.opensInNewTab')}</span>
          </a>
        </>
      )}
    </span>
  );
}

/** One white mark on the band (kit `.pband2 .marks .rk`): 28 px, a faint edge, words in ink. */
const markClasses =
  'inline-flex h-7 items-center rounded-field border border-on-card/20 bg-paper px-3 type-meta font-semibold text-on-card';

/** The writing rank as a mark ("Storyteller"), or nothing before the first rank. */
function RankMark({ handle }: { handle: string }) {
  const { t } = useForumsTranslation();
  const rank = useProfileRank(handle).data ?? null;
  if (rank === null) return null;
  return (
    <span className={markClasses} title={t('rank.chipTitle')} data-testid="rank-chip">
      <span className="sr-only">{t('rank.prefix')} </span>
      {t(`rank.names.${rank.rank}`)}
    </span>
  );
}

/** "Founding member" as a mark (WAITLIST-1). */
function FoundingMark() {
  const { t } = useTranslation('account');
  return <span className={markClasses}>{t('waitlist.foundingMember')}</span>;
}

/** The marks row: rank, badges and the presence line. */
function Marks({ profile }: { profile: WriterProfile }) {
  return (
    <div className="flex flex-wrap items-center gap-2">
      {!profile.iBlocked && <RankMark handle={profile.handle} />}
      {profile.isFoundingMember && <FoundingMark />}
      {profile.isTeacher && <TeacherBadgePill isPending={false} />}
      <PresenceLine profile={profile} />
    </div>
  );
}

/**
 * "1,284 followers · 7 stories · 43 chapters", in bold. Readers see each from the first one on;
 * the owner sees them exactly, zero included (S1-E20-02).
 *
 * @returns the line, or nothing while a reader has no number to see
 */
function NumbersLine({ profile }: { profile: WriterProfile }) {
  const { t, i18n } = usePeopleTranslation();
  const follow = useFollow({ kind: 'writer', handle: profile.handle });
  const numbers = new Intl.NumberFormat(i18n.language);
  const followers = follow.state?.followerCount ?? 0;
  const { stories, chapters } = profile.counts;
  const counted = [
    { count: followers, words: 'band.followers' as const },
    { count: stories, words: 'band.stories' as const },
    { count: chapters, words: 'band.chapters' as const },
  ];
  const parts = counted
    .filter(({ count }) => profile.isMe || hasSome(count))
    .map(({ count, words }) => t(words, { count, shown: numbers.format(count) }));
  if (parts.length === 0) return null;
  return <p className="m-0 type-label font-semibold text-on-card">{parts.join(' · ')}</p>;
}

/** The headline, or the bio when there is none, or the limited profile's note. */
function LeadLine({ profile }: { profile: WriterProfile }) {
  const { t } = usePeopleTranslation();
  let words = profile.headline !== '' ? profile.headline : profile.bio;
  if (profile.isLimited) words = t('profile.limitedNote', { name: profile.displayName });
  if (words === '') return null;
  return (
    <p className="member-words m-0 type-lead break-words whitespace-pre-line text-on-card">
      {words}
    </p>
  );
}

/**
 * Renders the band.
 *
 * @param props.profile - the profile on the page
 * @returns the section
 */
export function ProfileBand({ profile }: { profile: WriterProfile }) {
  return (
    <section aria-labelledby="profile-name" className="bg-card-sky text-on-card">
      <PageContainer className="flex flex-col items-start gap-6 py-10 min-[1024px]:flex-row min-[1024px]:items-center min-[1024px]:gap-10">
        <ProfileAvatar name={profile.displayName} handle={profile.handle} isOnBand />
        {/* max-w-full and wrap-anywhere: under 1024 px the band is a column with items-start, so
            this block takes its words' width; a name or bio typed as one long word must still
            break inside a 320 px window (size and fit rules; break test). */}
        <div className="flex max-w-full min-w-0 flex-1 flex-col gap-2 wrap-anywhere">
          <Marks profile={profile} />
          <h1
            id="profile-name"
            className="m-0 my-1 type-title break-words text-on-card min-[600px]:type-display min-[1200px]:type-display-1"
          >
            {profile.displayName}
          </h1>
          <LeadLine profile={profile} />
          {!profile.isLimited && <NumbersLine profile={profile} />}
        </div>
        <ProfileBandActions profile={profile} />
      </PageContainer>
    </section>
  );
}
