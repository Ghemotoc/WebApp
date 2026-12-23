/**
 * LinesReadersLoved: "Lines readers loved" on Writing (board D01's third `.lbox`, NEWLOOK-7a).
 *
 * The box (1 px line, 16 px corners, 24 px inside) with the heading in Literata 20/26, then up to
 * two yellow quote cards (kit .ixq: the yellow card fill with Revolver words, 16 px corners, 12 px
 * by 16 px inside, at most 440 px wide): a 12/16 semibold caption ("Under the Lift, chapter 2 ·
 * loved by 23") over the line in Literata 17/28, in curly quotes.
 * Where the lines come from: until the NEWLOOK-7a database part sends the most-loved lines across
 * every story, the box reads writer_chapter_insights() for the writer's most-read chapter and shows
 * its two most-loved lines (shares plus paragraph notes). The board says "saved by"; no one can
 * save a line yet, so the caption says "loved by" (docs/board-fixes.md). The "Where readers stop"
 * bar of the old "Lines and stops" isn't on any new-look board, so it left Writing with it.
 * Who uses it: YourWritingPage, once a chapter is out. What it calls: useChapterInsights.
 */
import { useTranslation } from 'react-i18next';

import { Notice } from '@/components/ui/Notice';
import { PassageLines } from '@/components/ui/PassageLines';

import type { DashboardChapter } from '../api/dashboard';
import type { LovedLine } from '../api/insights';
import { useChapterInsights } from '../hooks/useChapterInsights';
import { formatShownCount } from '../lib/dashboardNumbers';

/** How many lines the box shows, as on the board. */
const linesShown = 2;

/**
 * The writer's most-read published chapter, whose lines the box shows.
 *
 * @param chapters - every chapter of every story
 * @returns the chapter, or undefined before one is out
 */
function mostReadChapter(chapters: DashboardChapter[]): DashboardChapter | undefined {
  const published = chapters.filter((chapter) => chapter.status === 'published');
  // A hidden count ("fewer than 5") sorts as nought, so a shown count always wins.
  return [...published].sort((first, second) => (second.reads ?? 0) - (first.reads ?? 0))[0];
}

/** Where a line comes from: its story's title and the chapter's number. */
interface LinePlace {
  title: string;
  number: number;
}

/** One yellow quote card: the caption over the line. */
function LovedLineCard({ line, place }: { line: LovedLine; place: LinePlace }) {
  const { t, i18n } = useTranslation('writing');
  // A total from fewer than 5 readers says so instead of the number.
  const caption =
    line.total === null
      ? t('linesLoved.captionFew', { ...place })
      : t('linesLoved.caption', {
          ...place,
          count: formatShownCount(line.total, i18n.language, ''),
        });
  return (
    <figure className="m-0 flex max-w-[440px] flex-col gap-1 self-start rounded-card bg-card-yellow px-4 py-3 text-on-card">
      <figcaption className="type-meta font-semibold text-on-card">{caption}</figcaption>
      <blockquote className="m-0 font-story type-long text-on-card">
        {/* S1-E5-20: a stanza keeps its lines. */}
        <PassageLines passage={t('linesLoved.quote', { text: line.excerpt })} />
      </blockquote>
    </figure>
  );
}

/**
 * The lines to show and where they come from: the most-read chapter's two most-loved lines.
 *
 * @param chapters - every chapter of every story
 * @param storyTitles - story titles by slug
 * @returns the lines, their place, and whether the read failed or came back empty
 */
function useLovedLines(chapters: DashboardChapter[], storyTitles: Map<string, string>) {
  // Step 1: the chapter with the most reads is the one whose lines are worth showing.
  const chapter = mostReadChapter(chapters);
  const storySlug = chapter === undefined ? null : chapter.storySlug;
  const chapterCode = chapter === undefined ? null : chapter.chapterCode;
  const { insights, loadFailed } = useChapterInsights(storySlug, chapterCode);
  // Step 2: at most two lines, as the board draws them.
  const lines = insights === null ? [] : insights.lovedLines.slice(0, linesShown);
  const place: LinePlace = {
    title: storyTitles.get(storySlug ?? '') ?? '',
    number: chapter === undefined ? 0 : chapter.position,
  };
  return { lines, place, loadFailed, isEmpty: insights !== null && lines.length === 0 };
}

/**
 * Renders the box.
 *
 * @param props.chapters - every chapter of every story
 * @param props.storyTitles - story titles by slug, for the captions
 * @returns the section
 */
export function LinesReadersLoved({
  chapters,
  storyTitles,
}: {
  chapters: DashboardChapter[];
  storyTitles: Map<string, string>;
}) {
  const { t } = useTranslation('writing');
  const { lines, place, loadFailed, isEmpty } = useLovedLines(chapters, storyTitles);
  return (
    <section
      aria-labelledby="dashboard-loved-heading"
      className="flex min-w-0 flex-col gap-3 rounded-card border border-border p-5 sm:p-6"
    >
      <h2 id="dashboard-loved-heading" className="m-0 type-subheading text-ink-heading">
        {t('linesLoved.heading')}
      </h2>
      {loadFailed && <Notice tone="error">{t('linesLoved.loadFailed')}</Notice>}
      {!loadFailed && isEmpty && (
        <p className="m-0 type-body text-ink-muted">{t('linesLoved.empty')}</p>
      )}
      {lines.map((line) => (
        <LovedLineCard key={line.number} line={line} place={place} />
      ))}
    </section>
  );
}
