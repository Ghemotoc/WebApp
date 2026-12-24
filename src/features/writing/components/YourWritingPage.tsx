/**
 * YourWritingPage: "Writing", the writer's own stories and how readers respond (stories S1-E3-01,
 * S1-E3-05 and S1-E3-07; board D01, NEWLOOK-7a; user story 5.1).
 *
 * Who shows it: the router, at /write; the top bar's "Write" leads here.
 * What it shows, top to bottom, as board D01 draws it:
 * - WritingHeader: "Writing", the lead line and Continue chapter N, New story and Story Atlas;
 * - KeptSketchCard: the draft from the home page's small editor, while there is one (KEEPIT-1);
 * - WriterDashboardTop: "How readers respond" (the sky card), then "Followers over time" beside
 *   "Not published yet", then the first advert;
 * - StoryByStory: the stories as rows, the first one with a chapter out open with its table;
 * - "Lines readers loved" beside "Latest notes and comments", then the second advert;
 * - RecentlyDeleted, when a story was deleted in the last 30 days.
 * Board D04 (user story 5.4): a member with no story sees WriteEmptyState instead, which brings its
 * own page top ("Nothing written yet") and side column. The reader figures, the followers chart and the lower boxes wait until a chapter
 * is out, so nothing shows a row of zeros; the drafts box shows from the first story.
 * What it calls: useMyStories (stories_select_own) and useWriterDashboard (writer_dashboard()).
 * After creating a story, NewStoryPage lands here with a "saved" notice (router state).
 */
import { useState } from 'react';
import { useLocation } from 'react-router';

import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { PageAdSlot } from '@/features/ads/components/PageAdSlot';
import { guidesHomePath } from '@/features/guides/lib/guideAddresses';
import { HintSlot } from '@/features/tips/components/HintSlot';
import { SignInRedirect } from '@/features/auth/components/SignInRedirect';

import type { DashboardChapter, DashboardPeriod, WriterDashboard } from '../api/dashboard';
import type { MyStory } from '../api/stories';
import { useMyStories } from '../hooks/useMyStories';
import { useWriterDashboard } from '../hooks/useWriterDashboard';
import { liveStoriesFor } from '../lib/liveStories';
import { useYourWritingTranslation } from '../registerYourWritingTranslations';

import { KeptSketchCard } from './KeptSketchCard';
import { LatestComments } from './LatestComments';
import { LinesReadersLoved } from './LinesReadersLoved';
import { PromptNotSavedNotice } from './PromptNotSavedNotice';
import { RecentlyDeleted } from './RecentlyDeleted';
import { StoryByStory } from './StoryByStory';
import { WriteEmptyState } from './WriteEmptyState';
import { WriterDashboardTop } from './WriterDashboardTop';
import { WritingHeader } from './WritingHeader';

/**
 * Whether any chapter has ever been out, the moment reader numbers start (board D04: before it,
 * nothing shows a row of zeros).
 */
function hasChapterOut(chapters: DashboardChapter[]): boolean {
  return chapters.some((chapter) => chapter.firstPublishedAt !== null);
}

/** Story titles by slug, for the dashboard's draft rows. */
function titlesBySlug(stories: MyStory[]): Map<string, string> {
  return new Map(stories.map((story) => [story.slug, story.title]));
}

/** The dashboard's upper half, shown once the writer has a live story. */
function DashboardTopWhenReady({
  dashboard,
  loadFailed,
  stories,
  period,
  onPeriodChange,
}: {
  dashboard: WriterDashboard | null;
  loadFailed: boolean;
  stories: MyStory[];
  period: DashboardPeriod;
  onPeriodChange: (period: DashboardPeriod) => void;
}) {
  const { t } = useYourWritingTranslation();
  if (loadFailed) return <Notice tone="error">{t('yourWriting:dashboard.loadFailed')}</Notice>;
  if (dashboard === null) return null;
  return (
    <WriterDashboardTop
      dashboard={dashboard}
      hasChapterOut={hasChapterOut(dashboard.chapters)}
      period={period}
      onPeriodChange={onPeriodChange}
      storyTitles={titlesBySlug(stories)}
    />
  );
}

/**
 * The dashboard's lower half (board D01): "Lines readers loved" beside "Latest notes and comments"
 * from 1024 px, then the page's second advert (slot write position 2; staff turn it off or book it
 * in Sponsors › Placements).
 *
 * @param props.dashboard - the chapters and the latest comments
 * @param props.storyTitles - story titles by slug
 * @returns the two boxes and the advert
 */
function DashboardLowerHalf({
  dashboard,
  storyTitles,
}: {
  dashboard: WriterDashboard;
  storyTitles: Map<string, string>;
}) {
  return (
    <>
      <div className="grid items-start gap-5 min-[1024px]:grid-cols-2">
        <LinesReadersLoved chapters={dashboard.chapters} storyTitles={storyTitles} />
        <LatestComments comments={dashboard.latestComments} storyTitles={storyTitles} />
      </div>
      <PageAdSlot pageKey="write" position={2} className="w-full" />
    </>
  );
}

/**
 * What NewStoryPage said on the way here (router state): a story was just created, or its first
 * chapter couldn't be made.
 *
 * @returns justCreated and chapterFailed
 */
function useArrivalNotices() {
  const location = useLocation() as {
    state?: { createdSlug?: string; chapterFailed?: boolean } | null;
  };
  return {
    justCreated: typeof location.state?.createdSlug === 'string',
    chapterFailed: location.state?.chapterFailed === true,
  };
}

/**
 * What the page shows, worked out from the stories and the dashboard.
 *
 * @param writing - the writer's stories
 * @param dashboard - the writer dashboard, or null while it loads
 * @returns the live and deleted stories, the chapters and which parts show
 */
function usePageParts(writing: ReturnType<typeof useMyStories>, dashboard: WriterDashboard | null) {
  const liveStories = liveStoriesFor(writing.stories, 'all');
  const hasStories = writing.isSignedIn && liveStories.length > 0;
  return {
    liveStories,
    deletedStories: writing.stories.filter((story) => story.deletedAt !== null),
    chapters: dashboard?.chapters ?? [],
    hasStories,
    // Board D04: a signed-in member whose stories have loaded and come to none.
    hasNoStory:
      writing.isKnown && writing.isSignedIn && !writing.loadFailed && liveStories.length === 0,
    // The comments and the lines table wait for the first chapter out, like the figures.
    showsLowerHalf: hasStories && dashboard !== null && hasChapterOut(dashboard.chapters),
  };
}

/**
 * The notices for a member just arrived from New story: the story was made, or its first chapter
 * could not be (each only when it happened).
 *
 * @returns the notices, or nothing
 */
function ArrivalNotices() {
  const { t } = useYourWritingTranslation();
  const { justCreated, chapterFailed } = useArrivalNotices();
  return (
    <>
      <PromptNotSavedNotice />
      {justCreated && <Notice tone="success">{t('yourWriting:created')}</Notice>}
      {chapterFailed && <Notice tone="warning">{t('errors.chapterCreateFailed')}</Notice>}
    </>
  );
}

/**
 * Renders the page.
 *
 * @returns the Your writing screen
 */
export function YourWritingPage() {
  const { t } = useYourWritingTranslation();
  const writing = useMyStories();
  // The figures open on the last 30 days, as board D01 draws them (user story 5.1).
  const [period, setPeriod] = useState<DashboardPeriod>('last_30_days');
  const { dashboard, loadFailed } = useWriterDashboard(period);
  const parts = usePageParts(writing, dashboard);

  const storyTitles = titlesBySlug(parts.liveStories);
  // A visitor goes straight to log in and comes back to Write (Robert, 12 Dec 2026).
  if (writing.isKnown && !writing.isSignedIn) return <SignInRedirect />;

  return (
    <PageContainer className="tmc-rise flex flex-col gap-12 pt-12 pb-6">
      <title>{t('yourWriting:documentTitle')}</title>
      {!parts.hasNoStory && (
        <WritingHeader
          showsDetails={parts.hasStories}
          storyCount={parts.liveStories.length}
          chapters={parts.chapters}
          storyTitles={storyTitles}
        />
      )}
      {/* Board A16, H7: the hint for new members at the top, the first time on Write. */}
      <HintSlot hintKey="write_guides" controlId="write-heading" linkTo={guidesHomePath} />
      <ArrivalNotices />
      {/* The empty page (board D04) shows the card under its own page top instead. */}
      {!parts.hasNoStory && <KeptSketchCard />}
      {parts.hasStories && (
        <DashboardTopWhenReady
          dashboard={dashboard}
          loadFailed={loadFailed}
          stories={parts.liveStories}
          period={period}
          onPeriodChange={setPeriod}
        />
      )}
      {parts.hasNoStory ? (
        <WriteEmptyState />
      ) : (
        <StoryByStory writing={writing} chapterNumbers={parts.chapters} />
      )}
      {parts.showsLowerHalf && dashboard !== null && (
        <DashboardLowerHalf dashboard={dashboard} storyTitles={storyTitles} />
      )}
      <RecentlyDeleted stories={parts.deletedStories} />
    </PageContainer>
  );
}
