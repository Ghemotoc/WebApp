/**
 * StatsSaves: Saves and shares (story PREMIUM-4; board D22): how often readers put the story on a
 * bookshelf, on Saved for later or in their Library, and shared a link or a quote card.
 * Who uses it: StoryStatsBody (premium). What it calls: StatsSection and formatShownCount.
 */
import { formatShownCount } from '@/features/writing/lib/dashboardNumbers';

import type { StoryStats } from '../api/storyStats';
import { useStoryStatsTranslation } from '../registerStoryStatsTranslations';

import { StatsSection } from './StatsSection';

/** The five totals, in the board's order. */
const saveKeys = ['bookshelves', 'savedForLater', 'library', 'shares', 'quoteCards'] as const;

/**
 * Renders the section.
 *
 * @param saves - the five totals
 * @returns the section
 */
export function StatsSaves({ saves }: { saves: NonNullable<StoryStats['saves']> }) {
  const { t, i18n } = useStoryStatsTranslation();
  return (
    <StatsSection heading={t('saves.heading')}>
      <ul className="m-0 grid list-none grid-cols-2 gap-6 p-0 md:grid-cols-3 lg:grid-cols-5">
        {saveKeys.map((key) => (
          <li key={key} className="flex min-w-0 flex-col gap-1 border-t border-hairline pt-4">
            <span className="type-meta">{t(`saves.${key}`)}</span>
            <span className="font-heading type-title font-bold text-ink-heading">
              {formatShownCount(saves[key], i18n.language, t('fewerThanFive'))}
            </span>
          </li>
        ))}
      </ul>
    </StatsSection>
  );
}
