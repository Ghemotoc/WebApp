/**
 * StatsChapters: the free Chapters table (story PREMIUM-4; board D23): reads, likes and comments
 * per chapter, the same numbers as the writer dashboard, free for every writer.
 * Who uses it: StoryStatsBody (free). What it calls: StatsSection and StatsChapterRows.
 */
import { formatShownCount } from '@/features/writing/lib/dashboardNumbers';

import type { StatsChapter } from '../api/storyStats';
import { useStoryStatsTranslation } from '../registerStoryStatsTranslations';

import { StatsChapterRows } from './StatsChapterRows';
import { StatsSection } from './StatsSection';

/**
 * Renders the section.
 *
 * @param chapters - the published chapters in reading order
 * @param isEveryStory - true when every story is chosen
 * @returns the section
 */
export function StatsChapters({
  chapters,
  isEveryStory,
}: {
  chapters: StatsChapter[];
  isEveryStory: boolean;
}) {
  const { t, i18n } = useStoryStatsTranslation();
  const count = (value: number | null) =>
    formatShownCount(value, i18n.language, t('fewerThanFive'));
  return (
    <StatsSection heading={t('chapters.heading')} note={t('chapters.note')}>
      <StatsChapterRows
        chapters={chapters}
        isEveryStory={isEveryStory}
        headings={[t('chapters.reads'), t('chapters.likes'), t('chapters.comments')]}
        cells={(chapter) => [count(chapter.reads), count(chapter.likes), count(chapter.comments)]}
      />
    </StatsSection>
  );
}
