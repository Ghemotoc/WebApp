/**
 * readerUnit: what the reader calls the chapter it shows, "chapter" or "poem" (NEWLOOK-5b; board
 * B19: a Poetry story's parts are poems, so the bar says "Poem 3 of 8" and the end "Next: poem 4").
 *
 * The reader learns the story's category from the story page's answer, which arrives after the
 * chapter; until then (and for every other category) the words stay "chapter".
 * Who uses it: ChapterReading provides it; ChapterBar, ChapterReaderHeader, ChapterNavigation,
 * ChapterEnd and ChapterEndLine read it. What it calls: chapterUnitOf() in src/lib/chapter-kinds.ts.
 */
import { createContext, useContext } from 'react';

import type { ChapterUnit } from '@/lib/chapter-kinds';

/** The unit of the chapter on screen; "chapter" when nothing provides one. */
export const ReaderUnitContext = createContext<ChapterUnit>('chapter');

/**
 * Reads the unit of the chapter on screen.
 *
 * @returns "poem" in a Poetry story, else "chapter"
 */
export function useReaderUnit(): ChapterUnit {
  return useContext(ReaderUnitContext);
}
