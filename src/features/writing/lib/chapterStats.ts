/**
 * The numbers on a story's Chapters page (board D03 of the website new look, NEWLOOK-7a; user
 * story 5.3): the lead line under the story's title ("Ongoing · Young Adult · 3 chapters out, chapter 4
 * in draft") and each row's numbers at the right ("64 reads · 18 likes · 9 notes").
 *
 * Reads, likes and comments come from the writer dashboard's per-chapter totals
 * (writer_dashboard(), S1-E3-07), which already hide any count from one to four as null ("fewer
 * than 5", S1-E3-07 criterion 2), so a hidden count is simply left out of the row and no reader
 * is given away. A chapter readers can't open yet says "Not out yet" instead.
 * Who calls it: ManageChaptersHeader (the lead) and ManagedChapterRow (the row's numbers). What it
 * calls: nothing; it only counts and words what it is given.
 */
import type { TFunction } from 'i18next';

import type { DashboardChapter } from '../api/dashboard';
import type { ManagedChapter } from '../api/manageChapters';

/** The chapters by state, as the lead line needs them. */
export interface ChapterCounts {
  total: number;
  published: number;
  /** The number (place in the reading order) of the first draft, or null when none is a draft. */
  firstDraftNumber: number | null;
}

/**
 * Counts the live chapters readers can open and finds the first draft.
 *
 * @param chapters - the story's live chapters, in reading order
 * @returns the counts
 */
export function chapterCounts(chapters: ManagedChapter[]): ChapterCounts {
  // Step 1: the chapters readers can open now.
  const published = chapters.filter((chapter) => chapter.state === 'published').length;
  // Step 2: the first draft's place in the reading order, counted from 1.
  const draftIndex = chapters.findIndex((chapter) => chapter.state === 'draft');
  return {
    total: chapters.length,
    published,
    firstDraftNumber: draftIndex === -1 ? null : draftIndex + 1,
  };
}

/**
 * The chapter part of the lead line: "3 chapters out, chapter 4 in draft", "No chapters out yet";
 * for a book of poems "6 poems out, poem 7 in draft" (board D18, NEWLOOK-7a).
 *
 * @param t - a translate function that reads manageChapters.json by prefix
 * @param counts - from chapterCounts()
 * @param isPoetry - true for a book of poems
 * @returns the words
 */
export function chaptersLeadPart(t: TFunction, counts: ChapterCounts, isPoetry = false): string {
  const keys = isPoetry ? 'manageChapters:poemLead' : 'manageChapters:lead';
  // Step 1: how many are out.
  const out =
    counts.published === 0
      ? t(`${keys}.noneOut`)
      : t(`${keys}.chaptersOut`, { count: counts.published });
  // Step 2: the draft the writer is on, when there is one.
  if (counts.firstDraftNumber === null) return out;
  return `${out}, ${t(`${keys}.inDraft`, { number: counts.firstDraftNumber })}`;
}

/**
 * Finds one chapter's numbers on the dashboard.
 *
 * @param chapters - every chapter on the writer dashboard
 * @param chapterCode - the chapter
 * @returns its dashboard row, or undefined while loading or when it isn't there
 */
export function chapterNumbersOf(
  chapters: DashboardChapter[],
  chapterCode: string,
): DashboardChapter | undefined {
  return chapters.find((chapter) => chapter.chapterCode === chapterCode);
}

/**
 * The numbers at the right of a row: "64 reads · 18 likes · 9 notes", or "Not out yet" for a
 * chapter readers can't open. A count hidden by the "fewer than 5" rule, or still loading, is
 * left out; with nothing left the line is empty.
 *
 * @param t - a translate function that reads manageChapters.json by prefix
 * @param chapter - the row's chapter
 * @param numbers - its dashboard row, or undefined
 * @returns the line's words
 */
export function chapterNumbersText(
  t: TFunction,
  chapter: ManagedChapter,
  numbers: DashboardChapter | undefined,
): string {
  // Step 1: a chapter readers can't open has no numbers yet.
  if (chapter.state !== 'published') return t('manageChapters:numbers.notOutYet');
  if (numbers === undefined) return '';
  // Step 2: each shown count in the board's order; comments are the board's "notes".
  const parts: string[] = [];
  if (numbers.reads !== null)
    parts.push(t('manageChapters:numbers.reads', { count: numbers.reads }));
  if (numbers.likes !== null)
    parts.push(t('manageChapters:numbers.likes', { count: numbers.likes }));
  if (numbers.comments !== null) {
    parts.push(t('manageChapters:numbers.notes', { count: numbers.comments }));
  }
  return parts.join(' · ');
}
