/**
 * chapterPlace: the words for where a chapter stands in its story, "Chapter 14 of 15" or
 * "Chapter 14", and for when the next one comes out (bundle CALM-6; design handover "The last
 * chapter", "What readers see").
 *
 * Why two forms: readers see "of 15" only once the writer has marked a chapter as the last
 * (Robert's decision card "A switch when publishing", 20 Nov 2026, 12:43 UTC); until then the
 * app doesn't know how many chapters the story will have, so it says the number only.
 * Who calls it: ChapterBar, ChapterReaderHeader, ChapterNavigation, ChapterEnd and the story
 * page's chapter meta line.
 * What it calls: chapterDayWording() in src/lib/local-time.ts for the day, and chapterHeading() in
 * src/lib/chapter-kinds.ts for a prologue's or an epilogue's name (CHAPTER-KINDS).
 */
import type { TFunction } from 'i18next';

import { chapterHeading, unitContext, type ChapterUnit } from '@/lib/chapter-kinds';
import { chapterDayWording } from '@/lib/local-time';

import type { NextChapter, ReaderChapter } from '../api/chapter';

/**
 * "Chapter 14 of 15" while a last chapter is marked, "Chapter 14" otherwise, and the kind's name
 * for a prologue, an epilogue and the other unnumbered kinds (CHAPTER-KINDS): "Prologue". The
 * numbers count chapters only, so a prologue leaves chapter one as "Chapter 1 of 12".
 *
 * @param t - the reading namespace's translate function
 * @param chapter - the chapter's kind, its number among chapters and the marked last one's
 * @param unit - "poem" in a Poetry story: "Poem 3 of 8" (board B19); "chapter" when left out
 * @returns the text
 */
export function chapterPlaceText(
  t: TFunction<'reading'>,
  chapter: Pick<ReaderChapter, 'kind' | 'kindNumber' | 'lastKindNumber'>,
  unit: ChapterUnit = 'chapter',
): string {
  // Step 1: a prologue, an epilogue and the rest are named, never numbered.
  if (chapter.kind !== 'chapter' || chapter.kindNumber === null) return chapterHeading(t, chapter);
  // Step 2: a chapter, with "of N" only once the writer marked the last one (CALM-6).
  if (chapter.lastKindNumber === null) {
    return t('reader.kickerNumberOnly', { number: chapter.kindNumber, ...unitContext(unit) });
  }
  return t('reader.kicker', {
    number: chapter.kindNumber,
    total: chapter.lastKindNumber,
    ...unitContext(unit),
  });
}

/**
 * "Next chapter Thursday", or "Last chapter Thursday" when the next one is the marked last.
 *
 * @param t - the reading namespace's translate function
 * @param nextChapter - the next scheduled chapter, or null
 * @param language - the interface language
 * @param now - the moment to count from
 * @returns the text, or null when no chapter is scheduled (the line then doesn't show)
 */
export function nextChapterText(
  t: TFunction<'reading'>,
  nextChapter: NextChapter | null,
  language: string,
  now: Date,
): string | null {
  if (nextChapter === null) return null;
  // Step 1: the day, in the viewer's own calendar (Robert, 20 Nov 2026, 18:19 UTC).
  const wording = chapterDayWording(new Date(nextChapter.scheduledFor), now, language);
  let day: string;
  if (wording.kind === 'weekday')
    day = t('reader.chapterDay.weekday', { weekday: wording.weekday });
  else if (wording.kind === 'date') day = t('reader.chapterDay.date', { date: wording.date });
  else day = t(`reader.chapterDay.${wording.kind}`);
  // Step 2: the line, naming the last chapter when it is the one coming.
  return nextChapter.isLast
    ? t('reader.lastChapterDay', { day })
    : t('reader.nextChapterDay', { day });
}

/**
 * Whether a chapter ends its story: it is the one the writer marked as the last (CALM-6), so the
 * reader shows "That's the end of the story." and What next (BOOKS B06, user story 2.6).
 *
 * @param chapter - the chapter's number and the marked last chapter's number (null when none)
 * @returns true at the end of a story
 */
export function isStoryEnd(chapter: { number: number; lastChapterNumber: number | null }): boolean {
  return chapter.lastChapterNumber !== null && chapter.number === chapter.lastChapterNumber;
}
