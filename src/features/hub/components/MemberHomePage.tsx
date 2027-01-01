/**
 * MemberHomePage: Home for someone signed in, at / (user story 1.1; since NEWLOOK-3 board A01 of
 * the website new look, approved by Robert on 4 Dec 2026, 19:39 UTC; until 25 Nov 2026 this was
 * the top of /hub).
 *
 * Two columns from 1200 px (the board's main column and a 400 px side column, 48 px apart); one
 * column below, the side cards after the main ones.
 * Main column, top to bottom: the 48 px greeting; the tips for new members for the first two weeks
 * (board A16, LazyHomeTips); the writer's own invitations (writer of the
 * week, GAPS-12e; a home-page comment, GAPS-13) when there are any; the sky New chapter block
 * with its 140 px cover; What people are saying as two posts; Since the last visit; New from
 * writers you follow; Because you read with "Why this row?"; the page's one wide banner after
 * that second row (slot home_wide); then Trending with its genre chips and Completed
 * stories (the website home page's shelves, HomeShelves).
 * Side column: the yellow Writing card; Continue reading with 96 px covers; one side advert (slot
 * home_side, desktop only); This week (the writing days, HomeWritingWeek, NEWLOOK-3c); the
 * Writers' hub card; Talk this week.
 * The board's reading goal under This week and the faces row are features of their own (the
 * handover's Features tab), each its own pull request; until they land their places stay empty.
 * Who shows it: WebsiteHomePage, at /, when someone is signed in (the logo links to /).
 * What it calls: the Home* and Hub* sections below, BecauseYouReadShelf, PageAdSlot and
 * HomeShelves.
 */
import { PageContainer } from '@/components/ui/PageContainer';
import { brand } from '@/config/brand';
import { PageAdSlot } from '@/features/ads/components/PageAdSlot';
import { BecauseYouReadShelf } from '@/features/suggestions/components/BecauseYouReadShelf';
import { LazyHomeTips } from '@/features/tips/components/LazyHomeTips';
import { BooksOnce } from '@/features/discovery/components/BooksOnce';
import { HomeShelves } from '@/features/website/components/HomeShelves';

import { useHubTranslation } from '../registerHubTranslations';

import { HomeGreeting } from './HomeGreeting';
import { HomeHubCard } from './HomeHubCard';
import { HomeNewChapter } from './HomeNewChapter';
import { HomeSaying } from './HomeSaying';
import { HomeSideContinue } from './HomeSideContinue';
import { HomeSinceLastVisit } from './HomeSinceLastVisit';
import { HomeTalk } from './HomeTalk';
import { HomeWritingCard } from './HomeWritingCard';
import { HomeWritingWeek } from './HomeWritingWeek';
import { HubFollowingRow } from './HubFollowingRow';
import { HubHomeCommentInvitations } from './HubHomeCommentInvitations';
import { HubSpotlightInvitations } from './HubSpotlightInvitations';

/**
 * The main column: what the member came back for, then the rows.
 *
 * @param props.now - the page's one "now", for the greeting and the week's numbers
 * @returns the column
 */
function MainColumn({ now }: { now: Date }) {
  return (
    <div className="flex min-w-0 flex-col gap-10">
      <HomeGreeting now={now} />
      {/* Board A16: the tips for new members, the first two weeks only (features/tips). */}
      <LazyHomeTips />
      <HubSpotlightInvitations />
      <HubHomeCommentInvitations />
      <HomeNewChapter />
      <HomeSaying />
      <HomeSinceLastVisit now={now} />
      <HubFollowingRow />
      <BecauseYouReadShelf />
      {/* Board A01: the page's one wide banner, after the second row (slot home_wide; staff turn
          it off or book it in Sponsors › Placements). */}
      <PageAdSlot pageKey="home" position={1} className="w-full" />
      <BooksOnce>
        <HomeShelves withGenreChips />
      </BooksOnce>
    </div>
  );
}

/**
 * The side column: writing, reading, one advert, the hub and the talk.
 *
 * @param props.now - today, for the hub card's days left
 * @returns the column
 */
function SideColumn({ now }: { now: Date }) {
  const { t } = useHubTranslation();
  return (
    <aside aria-label={t('hub.home.sideLabel')} className="flex min-w-0 flex-col gap-5">
      <HomeWritingCard />
      <HomeSideContinue />
      {/* Board A01: one side advert (slot home_side), hidden under 1200 px like every side box. */}
      <PageAdSlot pageKey="home" position={2} isSpaceReserved={false} />
      <HomeWritingWeek />
      <HomeHubCard now={now} />
      <HomeTalk />
    </aside>
  );
}

/**
 * Renders Home for a signed-in member.
 *
 * @returns the page
 */
export function MemberHomePage() {
  const { t } = useHubTranslation();
  // One "now" for the whole page, so every "days left" agrees.
  const now = new Date();
  return (
    <PageContainer>
      <title>{t('hub.homeDocumentTitle', { productName: brand.productName })}</title>
      <div className="grid gap-12 pt-8 pb-16 min-[1200px]:grid-cols-[minmax(0,1fr)_400px]">
        <MainColumn now={now} />
        <SideColumn now={now} />
      </div>
    </PageContainer>
  );
}
