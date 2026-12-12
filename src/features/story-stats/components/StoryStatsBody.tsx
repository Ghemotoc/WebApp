/**
 * StoryStatsBody: the sections of Story stats under the choices (story PREMIUM-4).
 *
 * Premium (board D22): the totals with their change, Read-through, Countries and Language
 * editions, Best time to publish, Likes and comments per 100 reads beside Where reads come from,
 * Saves and shares, and Supporters and earnings. Free (board D23): the totals, the Chapters table,
 * then each premium section's heading with the Premium note, and Supporters and earnings.
 * Who uses it: StoryStatsPage. What it calls: the section components.
 */
import { HintSlot } from '@/features/tips/components/HintSlot';

import type { StoryStats } from '../api/storyStats';
import { useStoryStatsTranslation } from '../registerStoryStatsTranslations';

import { StatsChapters } from './StatsChapters';
import { StatsHours } from './StatsHours';
import { StatsPlaces } from './StatsPlaces';
import { StatsRates } from './StatsRates';
import { StatsReadThrough } from './StatsReadThrough';
import { StatsSaves } from './StatsSaves';
import { PremiumStatsSection } from './StatsSection';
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

/** The free sections: the Chapters table, then each premium section's note (board D23). */
function FreeSections({ stats, isEveryStory }: Omit<StoryStatsBodyProps, 'isComparing'>) {
  const { t } = useStoryStatsTranslation();
  const notes = [
    ['readThrough.headingFree', 'readThrough.premium'],
    ['places.headingFree', 'places.premium'],
    ['hours.heading', 'hours.premium'],
    ['rates.heading', 'rates.premium'],
    ['saves.headingFree', 'saves.premium'],
    ['sources.heading', 'sources.premium'],
  ];
  return (
    <>
      <StatsChapters chapters={stats.chapters} isEveryStory={isEveryStory} />
      {notes.map(([heading = '', sentence = '']) => (
        <PremiumStatsSection key={heading} heading={t(heading)} sentence={t(sentence)} />
      ))}
    </>
  );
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
