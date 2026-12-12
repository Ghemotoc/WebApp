/**
 * StoryStatsBody: the sections of Story stats under the choices (story PREMIUM-4).
 *
 * Premium (board D22): the totals with their change, Read-through, Countries and Language
 * editions, Best time to publish, Likes and comments per 100 reads beside Where reads come from,
 * Saves and shares, and Supporters and earnings. Free (board D23, once premium closes): the totals,
 * the Chapters table, and Supporters and earnings. The free page names no premium section: since V87
 * (Robert, 12 Dec 2026) no member page says what "comes with premium"; plan details live only in
 * Settings › Plan, /c/plans and Help.
 * Who uses it: StoryStatsPage. What it calls: the section components.
 */
import { HintSlot } from '@/features/tips/components/HintSlot';

import type { StoryStats } from '../api/storyStats';

import { StatsChapters } from './StatsChapters';
import { StatsHours } from './StatsHours';
import { StatsPlaces } from './StatsPlaces';
import { StatsRates } from './StatsRates';
import { StatsReadThrough } from './StatsReadThrough';
import { StatsSaves } from './StatsSaves';
import { StatsSources } from './StatsSources';
import { StatsSupporters } from './StatsSupporters';
import { StatsTotals } from './StatsTotals';

/** What the sections need. */
interface StoryStatsBodyProps {
  stats: StoryStats;
  isComparing: boolean;
  isEveryStory: boolean;
}

/** The premium sections, with their numbers. */
function PremiumSections({ stats, isEveryStory }: Omit<StoryStatsBodyProps, 'isComparing'>) {
  return (
    <>
      <StatsReadThrough readThrough={stats.readThrough} />
      <StatsPlaces countries={stats.countries ?? []} editions={stats.editions ?? []} />
      <StatsHours cells={stats.hours ?? []} />
      <div className="grid items-start gap-12 lg:grid-cols-2">
        <StatsRates chapters={stats.chapters} isEveryStory={isEveryStory} />
        <StatsSources sources={stats.sources ?? []} />
      </div>
      {stats.saves !== null && <StatsSaves saves={stats.saves} />}
    </>
  );
}

/** The free sections: the Chapters table alone (board D23; no premium notes since V87). */
function FreeSections({ stats, isEveryStory }: Omit<StoryStatsBodyProps, 'isComparing'>) {
  return <StatsChapters chapters={stats.chapters} isEveryStory={isEveryStory} />;
}

/**
 * Renders the sections.
 *
 * @returns the totals, the sections for the writer's plan, and Supporters and earnings
 */
export function StoryStatsBody({ stats, isComparing, isEveryStory }: StoryStatsBodyProps) {
  return (
    <div className="flex flex-col gap-16">
      <div className="flex flex-col gap-6">
        <StatsTotals stats={stats} isComparing={stats.deep && isComparing} />
        {/* Board A16, H3: the hint for new members beside the reads, once a chapter is out. */}
        {stats.chapters.length > 0 && (
          <HintSlot hintKey="story_stats" controlId="story-stats-totals" />
        )}
      </div>
      {stats.deep ? (
        <PremiumSections stats={stats} isEveryStory={isEveryStory} />
      ) : (
        <FreeSections stats={stats} isEveryStory={isEveryStory} />
      )}
      <StatsSupporters />
    </div>
  );
}
