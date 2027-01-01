/**
 * chapterFolding: which rows of a story's chapter list fold away until the reader opens them
 * (CALM-9; NEWLOOK-5a; two kinds of fold since S1-E20-13, board R8-StoryPage).
 *
 * A reader with a place sees the first two chapters, one fold row ("Chapters 3 to 12 · Read ·
 * Show 10") and the last three. Their own chapter (where "Continue chapter n" leads) always stays
 * in sight, so a fold can split in two around it.
 * Anyone else, a new reader or a visitor, sees the first eight chapters, and the rest folds away
 * behind one button under the list ("Show 21 chapters").
 * A run of one chapter never folds: its button would take as much room as the chapter itself.
 * Who calls it: StoryChapterList. What it calls: nothing; tested in chapterFolding.test.ts.
 */

/** How many chapters a reader without a place sees before the button. */
const CHAPTERS_SHOWN_TO_NEW_READERS = 8;

/** How many chapters stay in sight at the top of the list (board B01: 1 and 2). */
const CHAPTERS_KEPT_FIRST = 2;

/** How many chapters stay in sight at the end (board B01: 13, 14 and 15). */
const CHAPTERS_KEPT_LAST = 3;

/** The fewest chapters a fold row stands in for. */
const SMALLEST_FOLD = 2;

/** One fold row: the positions in the list it hides, first and last included. */
export interface ChapterFold {
  fromIndex: number;
  toIndex: number;
}

/**
 * The positions that always show a reader with a place: the first two, the last three and theirs.
 *
 * @param count - how many chapters the list has
 * @param placeIndex - the reader's chapter's position, never -1
 * @returns a check for one position
 */
function keptPositions(count: number, placeIndex: number): (index: number) => boolean {
  return (index) =>
    index < CHAPTERS_KEPT_FIRST || index >= count - CHAPTERS_KEPT_LAST || index === placeIndex;
}

/**
 * The one fold of a reader without a place: everything after the first eight.
 *
 * @param count - how many chapters the list has
 * @returns the fold, or none when it would hide a single chapter
 */
function foldAfterTheFirst(count: number): ChapterFold[] {
  if (count - CHAPTERS_SHOWN_TO_NEW_READERS < SMALLEST_FOLD) return [];
  return [{ fromIndex: CHAPTERS_SHOWN_TO_NEW_READERS, toIndex: count - 1 }];
}

/**
 * The fold rows, in list order.
 *
 * @param chapterCodes - the chapters' codes, in list order
 * @param placeCode - the chapter the reader stopped in, or null
 * @returns every run of two or more hidden chapters; empty when the list is short
 */
export function chapterFolds(chapterCodes: string[], placeCode: string | null): ChapterFold[] {
  const placeIndex = chapterCodes.indexOf(placeCode ?? '');
  if (placeIndex < 0) return foldAfterTheFirst(chapterCodes.length);
  const isKept = keptPositions(chapterCodes.length, placeIndex);
  const folds: ChapterFold[] = [];
  let runStart: number | null = null;
  // Step 1: walk the list one past its end, so a run that reaches the end still closes.
  for (let index = 0; index <= chapterCodes.length; index += 1) {
    const isHidden = index < chapterCodes.length && !isKept(index);
    if (isHidden && runStart === null) runStart = index;
    if (isHidden || runStart === null) continue;
    // Step 2: a run just ended; it folds only when it is long enough.
    if (index - runStart >= SMALLEST_FOLD) folds.push({ fromIndex: runStart, toIndex: index - 1 });
    runStart = null;
  }
  return folds;
}
