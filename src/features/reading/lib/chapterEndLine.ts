/**
 * chapterEndLine: the words of the line over the chapter's end row (boards B05 and B06 of the
 * website new look, kit `.endline`; NEWLOOK-5b).
 *
 * B05, with a next chapter out: "Next: chapter 15, The lamp room" over "New today · 2,480 words ·
 * 12 min" (the words since V85, Robert, 12 Dec 2026).
 * B06, after the chapter the writer marked as the last: "That's the end of the story" over
 * "Completed · 9 chapters". The latest chapter so far (B02) has no line.
 * The next chapter's minutes are worked out as get_chapter() does (200 words a minute, at least
 * one), from the story page's chapter list, so the line needs no extra request.
 * Who uses it: ChapterEndLine. What it calls: formatLocalShortDate, localFieldsFor and
 * wordCountText (storyWords.ts).
 */
import type { TFunction } from 'i18next';

import { formatLocalShortDate, localFieldsFor } from '@/lib/local-time';

import type { StoryPageChapter } from '../api/storyPage';

import { wordCountText } from './storyWords';

/** Words a reader gets through in a minute, as get_chapter()'s minutes_to_read counts them. */
const WORDS_PER_MINUTE = 200;

/**
 * A chapter's minutes to read, as get_chapter() works them out.
 *
 * @param wordCount - the chapter's published words, or null when unknown
 * @returns whole minutes, at least 1
 */
export function minutesForWords(wordCount: number | null): number {
  return Math.max(1, Math.ceil((wordCount ?? 0) / WORDS_PER_MINUTE));
}

/**
 * When the next chapter came out, in the viewer's own calendar: "New today", or its short date.
 *
 * @param publishedAt - when it came out (ISO), or null
 * @param language - the interface language
 * @param now - the moment to count from
 * @param t - the reading translations
 * @returns the words, or null when the date is unknown
 */
export function publishedWords(
  publishedAt: string | null,
  language: string,
  now: Date,
  t: TFunction<'reading'>,
): string | null {
  if (publishedAt === null) return null;
  const published = new Date(publishedAt);
  // Step: the same day in the viewer's calendar reads "New today" (board B05).
  if (localFieldsFor(published).date === localFieldsFor(now).date)
    return t('reader.endLine.newToday');
  return formatLocalShortDate(published, language);
}

/**
 * The meta words under "Next: chapter 15, The lamp room": when it came out, its words (V85,
 * board B05) and its minutes.
 *
 * @param next - the next chapter in the story page's list
 * @param language - the interface language
 * @param now - the moment to count from
 * @param t - the reading translations
 * @returns the parts, joined with " · " by the caller (the first one bold when it is "New today");
 *   words is null when the chapter has no count
 */
export function nextChapterFacts(
  next: StoryPageChapter,
  language: string,
  now: Date,
  t: TFunction<'reading'>,
): { when: string | null; isNew: boolean; words: string | null; minutes: string } {
  const when = publishedWords(next.publishedAt, language, now, t);
  // V85: the words from the published text, written the language's way ("2,480", "2.480").
  const hasWords = next.wordCount !== null && next.wordCount > 0;
  return {
    when,
    isNew: when === t('reader.endLine.newToday'),
    words: hasWords ? wordCountText(t, next.wordCount ?? 0, language) : null,
    minutes: t('reader.endLine.minutes', { count: minutesForWords(next.wordCount) }),
  };
}
