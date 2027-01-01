/**
 * The words written while the timer is on (story S1-E3-30; rules 6 and 7 of the drawing).
 *
 * They are the words added to the text on the page since Start, a paste included. The writer may
 * go to another chapter of the story while the timer runs, so each chapter keeps its own start and
 * the chapters add up.
 * Who uses it: useWritingTimer. What it calls: nothing.
 */

/** Each open chapter's words: when the timer first saw it, and now. The key is its code. */
export type TimedChapters = Readonly<Record<string, { atStart: number; now: number }>>;

/**
 * Notes how many words a chapter has now.
 *
 * @param chapters - the words so far
 * @param chapterCode - the chapter on the page
 * @param words - the words in its text
 * @returns the new record, or the same one when nothing changed
 */
export function noteWords(
  chapters: TimedChapters,
  chapterCode: string,
  words: number,
): TimedChapters {
  const seen = chapters[chapterCode];
  if (seen?.now === words) return chapters;
  return { ...chapters, [chapterCode]: { atStart: seen?.atStart ?? words, now: words } };
}

/** The words added since Start, over every chapter; never under 0, whatever was deleted. */
export function wordsWritten(chapters: TimedChapters): number {
  const added = Object.values(chapters).reduce((sum, { atStart, now }) => sum + now - atStart, 0);
  return Math.max(0, added);
}
