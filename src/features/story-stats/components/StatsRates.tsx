/**
 * StatsRates: Likes and comments per 100 reads (story PREMIUM-4; board D22), chapter by chapter,
 * so a short chapter and a long one compare fairly. A rate from fewer than 5 likes, comments or
 * reads says "fewer than 5" instead.
 * Who uses it: StoryStatsBody (premium). What it calls: StatsSection and StatsChapterRows.
 */
import { dateLocaleFor } from '@/lib/romania-time';

import type { StatsChapter } from '../api/storyStats';
import { useStoryStatsTranslation } from '../registerStoryStatsTranslations';

import { StatsChapterRows } from './StatsChapterRows';
import { StatsSection } from './StatsSection';

/**
 * Renders the section.
 *
 * @param chapters - the published chapters in reading order, with their rates
 * @param isEveryStory - true when every story is chosen
 * @returns the section
 */
export function StatsRates({
  chapters,
  isEveryStory,
}: {
  chapters: StatsChapter[];
  isEveryStory: boolean;
}) {
  const { t, i18n } = useStoryStatsTranslation();
  // One decimal, in the page's way of writing numbers ("14.2", "14,2").
  const rateFormat = new Intl.NumberFormat(dateLocaleFor(i18n.language), {
    minimumFractionDigits: 1,
    maximumFractionDigits: 1,
  });
  const rate = (value: number | null) =>
    value === null ? t('fewerThanFive') : rateFormat.format(value);
  return (
    <StatsSection heading={t('rates.heading')} note={t('rates.note')}>
      <StatsChapterRows
        chapters={chapters}
        isEveryStory={isEveryStory}
        headings={[t('rates.likes'), t('rates.comments')]}
        cells={(chapter) => [rate(chapter.likesPer100), rate(chapter.commentsPer100)]}
      />
    </StatsSection>
  );
}
