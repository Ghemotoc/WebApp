/**
 * StatsSources: Where reads come from (story PREMIUM-4; board D22): reads by the kind of page
 * they started from, one of six words, never a web address.
 * Who uses it: StoryStatsBody (premium). What it calls: StatsSection and StatsBars.
 */
import type { StoryStats } from '../api/storyStats';
import { useStatsView } from '../hooks/useStatsView';
import { useStoryStatsTranslation } from '../registerStoryStatsTranslations';

import { StatsBars } from './StatsBars';
import { StatsSection } from './StatsSection';

/**
 * Renders the section.
 *
 * @param sources - reads by source, in the fixed order
 * @returns the section
 */
export function StatsSources({ sources }: { sources: NonNullable<StoryStats['sources']> }) {
  const { t } = useStoryStatsTranslation();
  const [view, setView] = useStatsView();
  // Largest first, as the board draws them.
  const rows = [...sources]
    .sort((first, second) => (second.reads ?? 0) - (first.reads ?? 0))
    .map((row) => ({ key: row.source, label: t(`sources.names.${row.source}`), reads: row.reads }));
  return (
    <StatsSection
      heading={t('sources.heading')}
      note={t('sources.note')}
      view={{ value: view, onChange: setView }}
    >
      <StatsBars rows={rows} view={view} itemHeading={t('sources.item')} />
    </StatsSection>
  );
}
