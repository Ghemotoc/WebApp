/**
 * Tells the timer how many words the open chapter has (story S1-E3-30, rule 6 of the drawing).
 *
 * The words come from the text on the page, not from the last save. While no timer counts, the
 * text isn't read at all.
 * Who calls it: ChapterEditorPage. What it calls: the timer's noteChapterWords().
 */
import { useEffect } from 'react';

import { useTimer } from '../lib/writingTimerContext';

/**
 * Follows the chapter's words while the timer counts.
 *
 * @param chapterCode - the open chapter
 * @param readWords - counts the words in the text on the page, or null while the editor starts
 */
export function useTimedWords(chapterCode: string, readWords: () => number | null) {
  const { isCounting, noteChapterWords } = useTimer();
  // Every change in the text draws the editor again, so this is always the newest number.
  const words = isCounting ? readWords() : null;
  useEffect(() => {
    if (words !== null) noteChapterWords(chapterCode, words);
  }, [chapterCode, words, noteChapterWords]);
}
