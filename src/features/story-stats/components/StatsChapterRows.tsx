/**
 * StatsChapterRows: a table of chapters that shows the last five first and opens the rest with
 * "Show chapters 1 to 10" (story PREMIUM-4; boards D22 and D23). Both chapter tables use it: the
 * free Chapters table (reads, likes, comments) and premium's Likes and comments per 100 reads.
 * Who uses it: StatsChapters and StatsRates. What it calls: nothing beyond the words.
 */
import { useState, type ReactNode } from 'react';

import { buttonClassName } from '@/components/ui/buttonStyles';

import type { StatsChapter } from '../api/storyStats';
import { useStoryStatsTranslation } from '../registerStoryStatsTranslations';

/** How many chapters show before "Show chapters 1 to …". */
const shownAtFirst = 5;

/** What the table needs. */
interface StatsChapterRowsProps {
  chapters: StatsChapter[];
  /** The column headings after "Chapter". */
  headings: string[];
  /** The cells after the chapter's name, for one chapter. */
  cells: (chapter: StatsChapter) => ReactNode[];
  /** True when the chapters come from several stories, so each name says which. */
  isEveryStory: boolean;
}

/**
 * Renders the table.
 *
 * @returns the table and its "show more" button, or a quiet line when no chapter is out
 */
export function StatsChapterRows({
  chapters,
  headings,
  cells,
  isEveryStory,
}: StatsChapterRowsProps) {
  const { t } = useStoryStatsTranslation();
  const [isShowingAll, setIsShowingAll] = useState(false);
  if (chapters.length === 0)
    return <p className="m-0 type-body text-ink-muted">{t('chapters.empty')}</p>;
  // Step 1: the last five chapters, or all of them once asked.
  const hidden = isShowingAll ? 0 : Math.max(0, chapters.length - shownAtFirst);
  const shown = chapters.slice(hidden);
  return (
    <div className="flex flex-col items-center gap-4">
      <table className="w-full border-collapse type-body">
        <thead>
          <tr className="border-b border-hairline text-left type-meta">
            <th className="py-2 font-semibold">{t('chapters.chapter')}</th>
            {headings.map((heading) => (
              <th key={heading} className="py-2 font-semibold">
                {heading}
              </th>
            ))}
          </tr>
        </thead>
        <tbody>
          {shown.map((chapter) => (
            <tr
              key={`${chapter.storyTitle}-${chapter.position}`}
              className="border-b border-hairline"
            >
              <th scope="row" className="py-2 text-left font-semibold text-ink-heading">
                {isEveryStory && `${chapter.storyTitle} · `}
                {t('chapters.chapterNumber', { position: chapter.position })}
              </th>
              {cells(chapter).map((cell, index) => (
                <td key={headings[index]} className="py-2">
                  {cell}
                </td>
              ))}
            </tr>
          ))}
        </tbody>
      </table>
      {/* Step 2: the button that opens the earlier chapters, or folds them again. */}
      {(hidden > 0 || isShowingAll) && chapters.length > shownAtFirst && (
        <button
          type="button"
          className={buttonClassName({ variant: 'text' })}
          aria-expanded={isShowingAll}
          onClick={() => setIsShowingAll(!isShowingAll)}
        >
          {isShowingAll ? t('chapters.showFewer') : t('chapters.showEarlier', { last: hidden })}
        </button>
      )}
    </div>
  );
}
