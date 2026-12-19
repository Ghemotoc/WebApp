/**
 * WriterProfilePage: a writer's public profile, its Overview tab (story S1-E5-05, with S1-E6-05's
 * Follow; board C04 of the website new look, NEWLOOK-6).
 *
 * Who shows it: the router, at /u/:handle; the story page's writer card ("See profile") and the
 * followers list lead here.
 * What it shows, as drawn: the sky band across the page (ProfileBand: the initial, the marks, the
 * name, the headline, the numbers and Follow, Share, Report and Block), the tabs (Overview,
 * "Stories 7", Lists and bookshelves), then two columns from 1024 px (the rest and 480 px, 48 px
 * apart), one column below:
 *   - on the left, ProfileStories (three covers and the reading lists box), ProfileRecentPosts
 *     ("Recent posts in Together"), ProfileLibrary only when its owner opens the library to this
 *     reader (S1-E13-01; the board draws an owner who keeps it closed, docs/board-fixes.md) and
 *     the wide ad slot (S1-E12-01, position 1);
 *   - on the right, ProfileStats ("In numbers"), ProfileLevelsBox ("Writing rank and reading
 *     level") and the forum signature (ProfileSignatureCard, S1-E8-08; kept, docs/board-fixes.md).
 * The board's Milestones box waits for milestones a member chooses to show (the database part of
 * the bundle). Certificates come with their own story (S1-E2-11). No profile banners (Q50).
 * When the profile can't be shown (unknown username, removed, or this person blocks the
 * reader), the page says "This profile isn't available" and nothing more, so a block can't be
 * told from a missing profile. When the reader blocks the person, the band says so and offers
 * Unblock, and nothing under it is drawn.
 * What it calls: useWriterProfile → get_writer_profile() (ADR 0004: never the tables), and the
 * parts above, which read profile_activity(), profile_signature(), profile_rank() and
 * profile_reader_level().
 */
import { useParams } from 'react-router';

import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { SearchTitle } from '@/components/ui/SearchTitle';
import { PageAdSlot } from '@/features/ads/components/PageAdSlot';
import { ProfileSignatureCard } from '@/features/forums/components/ProfileSignatureCard';
import { useProfileSignature } from '@/features/forums/hooks/useForumSignatures';

import type { WriterProfile } from '../api/writerProfile';
import { useWriterProfile } from '../hooks/useWriterProfile';
import { usePeopleTranslation } from '../registerPeopleTranslations';

import { ProfileBand } from './ProfileBand';
import { ProfileLevelsBox } from './ProfileLevelsBox';
import { ProfileLibrary } from './ProfileLibrary';
import { ProfileRecentPosts } from './ProfileRecentPosts';
import { ProfileStats } from './ProfileStats';
import { ProfileStories } from './ProfileStories';
import { ProfileTabs } from './ProfileTabs';
import { ProfileUnavailable } from './ProfileUnavailable';
import { useFooterPageValues } from '@/app/shell/useFooterPageValues';

/** The two columns from 1024 px (board C04's `.pcols`: the rest and 480 px, 48 px apart). */
const columnsClasses =
  'grid gap-12 pt-8 pb-12 min-[1024px]:grid-cols-[minmax(0,1fr)_480px] min-[1024px]:items-start';

/**
 * The right-hand column: In numbers, the rank and reading level box and the forum signature.
 *
 * @param props.profile - the profile
 * @returns the column
 */
function ProfileSideColumn({ profile }: { profile: WriterProfile }) {
  const hasSignature = (useProfileSignature(profile.handle).data ?? null) !== null;
  return (
    <div className="flex min-w-0 flex-col gap-6">
      <ProfileStats profile={profile} />
      <ProfileLevelsBox handle={profile.handle} name={profile.displayName} />
      {hasSignature && <ProfileSignatureCard handle={profile.handle} name={profile.displayName} />}
    </div>
  );
}

/**
 * The tabs and the two columns under the band.
 *
 * @param props.profile - the profile
 * @returns the overview
 */
function ProfileOverview({ profile }: { profile: WriterProfile }) {
  return (
    <>
      <ProfileTabs handle={profile.handle} storyCount={profile.counts.stories} current="overview" />
      <PageContainer className={columnsClasses}>
        <div className="flex min-w-0 flex-col gap-12">
          <ProfileStories profile={profile} />
          <ProfileRecentPosts handle={profile.handle} />
          {/* The library shelf, when the owner lets this reader see it (S1-E13-01). */}
          <ProfileLibrary profile={profile} />
          {/* The wide ad slot (S1-E12-01); a profile has no category, so no context. */}
          <PageAdSlot pageKey="profile" position={1} />
        </div>
        <ProfileSideColumn profile={profile} />
      </PageContainer>
    </>
  );
}

/**
 * The writer's name for the footer's summary: the pen name, or "@username" without one.
 *
 * @param profile - the profile's name and username
 * @returns the name
 */
function footerNameOf(profile: { displayName: string; handle: string }): string {
  return profile.displayName === profile.handle ? `@${profile.handle}` : profile.displayName;
}

/**
 * Renders the page.
 *
 * @returns the profile, a wait, or "not available"
 */
export function WriterProfilePage() {
  const { t } = usePeopleTranslation();
  const { handle = '' } = useParams();
  const { profile, isLoaded, loadFailed } = useWriterProfile(handle);
  // FOOTER-SEO-1: the footer's summary names the writer: the pen name, else @username (Robert,
  // 11 Dec 2026: never a real name).
  useFooterPageValues(profile ? { name: footerNameOf(profile) } : null);

  if (loadFailed) {
    return (
      <PageContainer className="pt-12 pb-6">
        <Notice tone="error">{t('profile.loadFailed')}</Notice>
      </PageContainer>
    );
  }
  if (!isLoaded) return <PagePlaceholder shape="list" />;
  if (profile === null) {
    return (
      <PageContainer className="tmc-rise pt-12 pb-6">
        <ProfileUnavailable />
      </PageContainer>
    );
  }
  return (
    <div className="tmc-rise">
      {/* SEO-FIX-5: the name and username, then words for a profile while they fit 60
          characters, then the site's name (src/lib/searchTitle.ts). */}
      <SearchTitle title={`${profile.displayName} (@${profile.handle})`} kind="profile" />
      <ProfileBand profile={profile} />
      {!profile.iBlocked && <ProfileOverview profile={profile} />}
    </div>
  );
}
