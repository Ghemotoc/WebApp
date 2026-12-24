/**
 * ChapterStatsTable: one story's numbers per chapter on Writing (story S1-E3-07; board D01's
 * `.tbox` under the open row of "Story by story", NEWLOOK-7a).
 *
 * The new look: a table in a 1 px framed box with 12 px corners; the header row on the box fill
 * in 13/18 semibold meta words; the columns Chapter, State, Reads, Likes and Notes; each chapter
 * "1 · The night porter" in semibold, its state in words with the day after a middot ("Published ·
 * 12 November 2026", a draft's state in bold: "Draft · saved just now"); and a middot in every
 * number cell of a chapter that isn't out. Read-through left this table (board D01; it stays in
 * Story stats, board D22). The caption is for screen readers only, as the board draws none.
 * The table scrolls sideways on small screens inside a labelled focusable region, so a keyboard
 * can scroll it too (WCAG 2.1.1). Every count from fewer than 5 readers reads "fewer than 5".
 * Who uses it: WriterStoryRow. Its rows come from useWriterDashboard (writer_dashboard()).
 */
import { timeAgo } from '@/features/comments/lib/timeAgo';
import { formatLocalDate } from '@/lib/local-time';

import type { DashboardChapter } from '../api/dashboard';
import { dashboardChapterState } from '../lib/dashboardChapters';
import { formatShownCount } from '../lib/dashboardNumbers';
import { useManageChaptersTranslation } from '../registerManageChaptersTranslations';
import { useYourWritingTranslation } from '../registerYourWritingTranslations';

/** The header cells: 13/18 semibold meta words on the box fill (kit .tbox th). */
const headerCell = 'bg-surface px-4 py-3 text-left type-meta font-semibold';

/** The body cells: 15/24 with a hairline above each row. */
const bodyCell = 'border-t border-hairline px-4 py-3 text-left align-top';

/**
 * The words after the state: the day it went out or goes out, or how long ago a draft was saved.
 *
 * @param chapter - the chapter's row
 * @param language - the interface language
 * @param savedWords - "saved {{when}}" from the writing texts
 * @returns the words, or null
 */
function stateDetail(
  chapter: DashboardChapter,
  language: string,
  savedWords: (when: string) => string,
): string | null {
  // Step 1: a draft says how long ago it was saved ("saved just now", board D01).
  if (chapter.status === 'draft' && chapter.draftSavedAt !== null) {
    return savedWords(timeAgo(chapter.draftSavedAt, language));
  }
  // Step 2: otherwise the day it goes out or went out.
  const moment = chapter.scheduledFor ?? chapter.firstPublishedAt;
  return moment === null ? null : formatLocalDate(new Date(moment), language);
}

/**
 * One chapter's row.
 *
 * @param props.chapter - the chapter's numbers
 * @returns the table row
 */
function ChapterStatsRow({ chapter }: { chapter: DashboardChapter }) {
  useYourWritingTranslation();
  const { t, i18n } = useManageChaptersTranslation();
  const fewer = t('yourWriting:dashboard.fewerThanFive');
  const state = dashboardChapterState(chapter);
  const isOut = state === 'published';
  // A chapter not out has no numbers: a middot stands in each cell, as on the board.
  const count = (value: number | null) =>
    isOut ? formatShownCount(value, i18n.language, fewer) : '·';
  const title = chapter.title === '' ? t('manageChapters:untitled') : chapter.title;
  const detail = stateDetail(chapter, i18n.language, (when) =>
    t('yourWriting:dashboard.notPublished.savedWhen', { when }),
  );
  return (
    <tr>
      <th scope="row" className={`${bodyCell} font-semibold text-ink-heading`}>
        {t('yourWriting:dashboard.table.row', { number: chapter.position, title })}
      </th>
      <td className={bodyCell}>
        <span className={isOut ? undefined : 'font-semibold text-ink-heading'}>
          {t(`manageChapters:state.${state}`)}
        </span>
        {detail !== null && ` · ${detail}`}
      </td>
      <td className={bodyCell}>{count(chapter.reads)}</td>
      <td className={bodyCell}>{count(chapter.likes)}</td>
      <td className={bodyCell}>{count(chapter.comments)}</td>
    </tr>
  );
}

/** What the table needs. */
export interface ChapterStatsTableProps {
  storyTitle: string;
  chapters: DashboardChapter[];
}

/**
 * Renders the table.
 *
 * @param props.storyTitle - the story's title, for the region's name
 * @param props.chapters - the story's chapters with their numbers
 * @returns the framed, scrollable table
 */
export function ChapterStatsTable({ storyTitle, chapters }: ChapterStatsTableProps) {
  useYourWritingTranslation();
  const { t } = useManageChaptersTranslation();
  const columns = ['chapter', 'status', 'reads', 'likes', 'comments'] as const;
  return (
    <div
      role="region"
      tabIndex={0}
      aria-label={t('yourWriting:dashboard.table.regionLabel', { title: storyTitle })}
      className="overflow-x-auto rounded-field border border-border"
    >
      <table className="w-full min-w-[560px] border-collapse type-body tabular-nums">
        <caption className="sr-only">{t('yourWriting:dashboard.table.caption')}</caption>
        <thead>
          <tr>
            {columns.map((column) => (
              <th key={column} scope="col" className={headerCell}>
                {t(`yourWriting:dashboard.table.${column}`)}
              </th>
            ))}
          </tr>
        </thead>
        <tbody>
          {chapters.map((chapter) => (
            <ChapterStatsRow key={chapter.chapterCode} chapter={chapter} />
          ))}
        </tbody>
      </table>
    </div>
  );
}
