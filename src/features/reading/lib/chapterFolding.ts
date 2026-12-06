/**
 * chapterFolding: which rows of a story's chapter list fold away until the reader opens them
 * (CALM-9; redrawn for board B01 in NEWLOOK-5a).
 *
 * Board B01 lists the first two chapters, one fold row ("Chapters 3 to 12 · Read · Show 10") and
 * the last three, at every width. The reader's own chapter (where "Continue chapter n" leads)
 * always stays in sight, so a fold can split in two around it. A run of one chapter never folds:
 * a "Show 1" row would take as much room as the chapter itself.
 * Who calls it: StoryChapterList. What it calls: nothing; tested in chapterFolding.test.ts.
 */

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
 * The positions that always show: the first two, the last three and the reader's place.
 *
 * @param count - how many chapters the list has
 * @param placeIndex - the reader's chapter's position, or -1 when they have none here
 * @returns a check for one position
 */
function keptPositions(count: number, placeIndex: number): (index: number) => boolean {
  return (index) =>
    index < CHAPTERS_KEPT_FIRST || index >= count - CHAPTERS_KEPT_LAST || index === placeIndex;
}

/**
 * The fold rows, in list order.
 *
 * @param chapterCodes - the chapters' codes, in list order
 * @param placeCode - the chapter the reader stopped in, or null
 * @returns every run of two or more hidden chapters; empty when the list is short
 */
export function chapterFolds(chapterCodes: string[], placeCode: string | null): ChapterFold[] {
  const isKept = keptPositions(chapterCodes.length, chapterCodes.indexOf(placeCode ?? ''));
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
