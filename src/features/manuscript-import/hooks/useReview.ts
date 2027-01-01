/**
 * The writer's changes on the review page: rename, join, split, leave out and put back (story
 * S1-E3-31, board D25).
 *
 * After each change the focus goes to the changed chapter's row, because the button that was
 * pressed may be gone.
 * Who calls it: useManuscriptImport. What it calls: lib/reviewChapters.ts and lib/splitChapter.ts;
 * ReviewStep moves the focus (useRowFocus).
 */
import { useState } from 'react';

import {
  chapterAbove,
  isTooLong,
  joinWithAbove,
  leaveOut,
  renameChapter,
  type ReviewChapter,
} from '../lib/reviewChapters';
import { splitChapter, type SplitPoint } from '../lib/splitChapter';

/** Which control of a row takes the focus: its last button, or its "Split in two". */
export interface FocusWish {
  id: string;
  control: 'last' | 'split';
}

/** Why Save was refused. */
export type ReviewProblem = 'tooLong' | 'allLeftOut';

/**
 * Keeps the list and its changes.
 *
 * @returns the chapters, those that will be saved, start(chapters), one function per change, the
 *   chapter being split, and check(), which says whether the list can be saved
 */
export function useReview() {
  const [chapters, setChapters] = useState<ReviewChapter[]>([]);
  const [splittingId, setSplittingId] = useState<string | null>(null);
  const [problem, setProblem] = useState<ReviewProblem | null>(null);
  const [focusWish, setFocusWish] = useState<FocusWish | null>(null);
  const kept = chapters.filter((chapter) => !chapter.isLeftOut);

  /** Shows a changed list and moves the focus to one of its rows. */
  function change(next: ReviewChapter[], focusId: string) {
    setProblem(null);
    setChapters(next);
    setFocusWish({ id: focusId, control: 'last' });
  }

  return {
    chapters,
    kept,
    focusWish,
    problem,
    splitting: chapters.find((chapter) => chapter.id === splittingId) ?? null,
    start: (found: ReviewChapter[]) => {
      setProblem(null);
      setChapters(found);
    },
    rename: (id: string, title: string) => change(renameChapter(chapters, id, title), id),
    join: (id: string) => change(joinWithAbove(chapters, id), chapterAbove(chapters, id)?.id ?? id),
    leaveOut: (id: string) => change(leaveOut(chapters, id, true), id),
    putBack: (id: string) => change(leaveOut(chapters, id, false), id),
    openSplit: setSplittingId,
    closeSplit: () => setSplittingId(null),
    split: (id: string, point: SplitPoint, secondTitle: string) => {
      setSplittingId(null);
      change(splitChapter(chapters, id, point, secondTitle), id);
    },
    /** True when every chapter can be saved; otherwise shows why not. */
    check: (): boolean => {
      const tooLong = kept.find(isTooLong);
      if (tooLong !== undefined) {
        setProblem('tooLong');
        setFocusWish({ id: tooLong.id, control: 'split' });
        return false;
      }
      setProblem(kept.length === 0 ? 'allLeftOut' : null);
      return kept.length > 0;
    },
  };
}

/** What useReview() gives back. */
export type Review = ReturnType<typeof useReview>;
