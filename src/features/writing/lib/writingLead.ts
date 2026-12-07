/**
 * writingLead: the line under "Writing" on board D01 (NEWLOOK-7a), "Four stories. Chapter 4 of
 * Under the Lift is waiting, and 3 readers with it."
 *
 * Who calls it: WritingHeader. What it calls: nothing; it only puts locale strings together.
 * The board writes small counts as words ("Four stories"), so counts from 2 to 10 take
 * yourWriting.lead.numberWords and larger counts stay as digits. The readers who wait come from
 * readers_waiting() (useReadersWaiting): a count under 5 is never shown (the "fewer than 5" rule,
 * S1-E3-07), so then the line simply says the chapter is waiting.
 */
import type { TFunction } from 'i18next';

import type { ReadersWaiting } from '@/features/hub/hooks/useReadersWaiting';

/** The chapter the writer left unfinished, as the lead names it. */
export interface WaitingChapter {
  /** The chapter's number in its story. */
  number: number;
  /** The story's title. */
  storyTitle: string;
}

/** Counts the board spells out as words; anything else is written in digits. */
const countsAsWords = new Set([2, 3, 4, 5, 6, 7, 8, 9, 10]);

/**
 * The first sentence: how many stories the writer has.
 *
 * @param t - the writing translations
 * @param storyCount - the live stories (deleted ones left out)
 * @returns "One story.", "Four stories." or "14 stories."
 */
function storiesSentence(t: TFunction, storyCount: number): string {
  // Step 1: small counts as words, as the board writes them.
  const words = countsAsWords.has(storyCount)
    ? t(`yourWriting.lead.numberWords.${storyCount}`)
    : String(storyCount);
  // Step 2: the plural form picks "story" or "stories" (en and ro have _one, _few, _other).
  return t('yourWriting.lead.stories', { count: storyCount, words });
}

/**
 * The second sentence: the chapter waiting to be finished, with its readers when there are 5 or
 * more of them.
 *
 * @param t - the writing translations
 * @param waiting - the latest draft chapter
 * @param readers - how many readers wait for the story's next chapter
 * @returns the sentence
 */
function waitingSentence(t: TFunction, waiting: WaitingChapter, readers: ReadersWaiting): string {
  const place = { number: waiting.number, title: waiting.storyTitle };
  if (readers.kind === 'count' && readers.count > 0) {
    return t('yourWriting.lead.waitingWithReaders', {
      ...place,
      count: readers.count,
      readers: readers.count,
    });
  }
  return t('yourWriting.lead.waiting', place);
}

/**
 * Puts the lead together.
 *
 * @param t - the writing translations
 * @param storyCount - the live stories
 * @param waiting - the latest draft chapter, or null when no chapter is in draft
 * @param readers - the readers waiting for that story's next chapter
 * @returns the line, or an empty string with no story (board D04 shows its own words then)
 */
export function writingLead(
  t: TFunction,
  storyCount: number,
  waiting: WaitingChapter | null,
  readers: ReadersWaiting,
): string {
  if (storyCount === 0) return '';
  const sentences = [storiesSentence(t, storyCount)];
  if (waiting !== null) sentences.push(waitingSentence(t, waiting, readers));
  return sentences.join(' ');
}
