/**
 * StoryStatsPage: Story stats at /write/stats (every story) and /write/stats/<story> (story
 * PREMIUM-4; Robert, 30 Nov 2026; boards D22 premium and D23 free).
 *
 * Every number is a total and anything under 5 says "fewer than 5"; only the writer sees them
 * (story_stats() refuses anyone else). While premium is open to all, everyone sees the premium
 * page with the "Free while we test" notice; once it closes a free writer sees D23.
 * Who opens it: "See all stats" on the writer dashboard and "Story stats" on each story card.
 * What it calls: useStoryStats, usePremium('story_stats_deep'), useMyStories and the sections.
 */
import { useState, type ReactNode } from 'react';
import { useNavigate, useParams } from 'react-router';

import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { Breadcrumb } from '@/components/ui/Breadcrumb';
import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { useSession } from '@/features/auth/hooks/useSession';
import { PremiumTestNotice } from '@/features/premium/components/PremiumTestNotice';
import { usePremium } from '@/features/premium/hooks/usePremium';
import { useMyStories } from '@/features/writing/hooks/useMyStories';

import { useStoryStats } from '../hooks/useStoryStats';
import { daysOfPeriod, freeStatsPeriods, romanianToday } from '../lib/statsPeriods';
import { useStoryStatsTranslation } from '../registerStoryStatsTranslations';

import { StatsDownloadButton } from './StatsDownloadButton';
import { StatsFilters, type StatsChoice } from './StatsFilters';
import { StoryStatsBody } from './StoryStatsBody';

/**
 * The writer's choices, with the story taken from the address: picking another story moves to its
 * address, so a link to one story's stats can be shared with oneself.
 *
 * @returns the choice, its setter, and whether premium periods may be used
 */
function useStatsChoice() {
  const { storySlug = '' } = useParams();
  const navigate = useNavigate();
  const { canUse, openToAll } = usePremium('story_stats_deep');
  const [choice, setChoice] = useState<Omit<StatsChoice, 'storySlug'>>({
    period: '30d',
    ownDays: { firstDay: '', lastDay: '' },
    isComparing: true,
  });
  // Step 1: a free writer keeps to the free periods (board D23).
  const period = canUse || freeStatsPeriods.includes(choice.period) ? choice.period : '30d';
  const shown: StatsChoice = { ...choice, period, storySlug };
  // Step 2: a new story changes the address; the other choices stay.
  const change = (next: StatsChoice) => {
    const { storySlug: nextSlug, ...rest } = next;
    setChoice(rest);
    if (nextSlug !== storySlug)
      void navigate(nextSlug === '' ? '/write/stats' : `/write/stats/${nextSlug}`);
  };
  return { choice: shown, change, isDeep: canUse, openToAll };
}

/** The title, the intro, Download CSV and, while premium is open to all, the test notice. */
function StatsHeader({ download, openToAll }: { download: ReactNode; openToAll: boolean }) {
  const { t } = useStoryStatsTranslation();
  return (
    <header className="flex flex-col gap-4">
      <h1 className="m-0 page-title">{t('title')}</h1>
      <p className="m-0 type-body">{t('intro')}</p>
      {download}
      {openToAll && <PremiumTestNotice sentence={t('testNotice')} />}
    </header>
  );
}

/** The numbers, or what stands in for them while loading, on failure or for another's story. */
function StatsResult({
  query,
  isComparing,
  isEveryStory,
}: {
  query: ReturnType<typeof useStoryStats>;
  isComparing: boolean;
  isEveryStory: boolean;
}) {
  const { t } = useStoryStatsTranslation();
  if (query.loadFailed) return <Notice tone="error">{t('loadFailed')}</Notice>;
  if (query.stats === null) return <Notice tone="info">{t('notFound')}</Notice>;
  if (query.stats === undefined) return <PagePlaceholder shape="text" isInsidePage />;
  return (
    <StoryStatsBody stats={query.stats} isComparing={isComparing} isEveryStory={isEveryStory} />
  );
}

/**
 * Renders the page.
 *
 * @returns the page
 */
export function StoryStatsPage() {
  const { t } = useStoryStatsTranslation();
  const { userId, isKnown } = useSession();
  const { stories } = useMyStories();
  const { choice, change, isDeep, openToAll } = useStatsChoice();
  const days = daysOfPeriod(choice.period, romanianToday(new Date()), choice.ownDays);
  const query = useStoryStats(
    days === null
      ? null
      : { storySlug: choice.storySlug === '' ? null : choice.storySlug, ...days },
  );
  const liveStories = stories.filter((story) => story.deletedAt === null);
  const title =
    liveStories.find((story) => story.slug === choice.storySlug)?.title ?? t('everyStory');
  return (
    <PageContainer className="flex flex-col gap-12 py-8">
      <title>{t('title')}</title>
      <div className="flex flex-col gap-4">
        <Breadcrumb
          label={t('breadcrumbLabel')}
          steps={[{ label: t('writing'), to: '/write' }, { label: title }, { label: t('title') }]}
        />
        <StatsHeader
          openToAll={openToAll}
          download={<StatsDownloadButton stats={query.stats} title={title} days={days} />}
        />
      </div>
      {isKnown && userId === null && (
        <p className="m-0 type-body text-ink-muted">{t('signedOut')}</p>
      )}
      {userId !== null && (
        <>
          <StatsFilters
            stories={liveStories}
            choice={choice}
            onChange={change}
            isDeep={isDeep}
            days={days}
          />
          <StatsResult
            query={query}
            isComparing={choice.isComparing}
            isEveryStory={choice.storySlug === ''}
          />
        </>
      )}
    </PageContainer>
  );
}
