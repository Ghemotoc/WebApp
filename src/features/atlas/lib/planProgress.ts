/**
 * The words written against the story's target, for the at-a-glance page (story S1-E17-06:
 * "the total words written show against the story target as a number and a progress bar with a
 * text equivalent").
 *
 * Who calls it: WordsProgress.
 */

/**
 * How far the drafts are towards the target, as a whole percentage.
 *
 * @param wordsWritten - the words in the chapters' drafts
 * @param wordTarget - the story's target (1 or more; the database refuses 0)
 * @returns 0 to 100; past the target it stays at 100 (the number beside it says how far past)
 */
export function percentOfTarget(wordsWritten: number, wordTarget: number): number {
  if (wordTarget <= 0) return 0;
  const percent = Math.floor((wordsWritten / wordTarget) * 100);
  return Math.min(100, Math.max(0, percent));
}

/** What a story has written, in each unit a target can count (NEWLOOK-8a-2, board E38). */
export interface WrittenSoFar {
  words: number;
  lines: number;
  /** Poems (or chapters): every live one, drafts included. */
  poems: number;
}

/**
 * How much is written in the unit the target counts: "8 of 30" poems, "154 of 600" lines or
 * words as before (board E38).
 *
 * @param unit - what the target counts
 * @param written - the words, lines and poems written
 * @returns the number to set against the target
 */
export function writtenInUnit(unit: 'words' | 'lines' | 'poems', written: WrittenSoFar): number {
  if (unit === 'poems') return written.poems;
  if (unit === 'lines') return written.lines;
  return written.words;
}
