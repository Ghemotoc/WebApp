/**
 * The three steps of an import: choose a file, review the chapters, save them as drafts (story
 * S1-E3-31, boards D24 to D27).
 *
 * Who calls it: ImportManuscriptPage. What it calls: useManuscriptFile (step 1), useReview (step 2)
 * and useSaveChapters (step 3); when all are saved, the story's Chapters page opens and says so.
 */
import { useState } from 'react';
import { useNavigate } from 'react-router';

import type { MyStory } from '@/features/writing/api/stories';
import { useUnsavedWarning } from '@/lib/forms/useUnsavedWarning';

import { importedState } from '../lib/importedState';
import { withChanges } from '../lib/reviewChapters';
import { useManuscriptFile, type ReadManuscript } from './useManuscriptFile';
import { useReview } from './useReview';
import { useSaveChapters } from './useSaveChapters';

/** The steps, counted from 0 as the step row counts them. */
export const importSteps = { choose: 0, review: 1, save: 2 } as const;

/**
 * Keeps the open step and what each step holds.
 *
 * @param story - the story the chapters go into
 * @returns the open step, the manuscript, the file, review and saving hooks, and the moves
 */
export function useManuscriptImport(story: MyStory) {
  const navigate = useNavigate();
  const [step, setStep] = useState<number>(importSteps.choose);
  const [manuscript, setManuscript] = useState<ReadManuscript | null>(null);
  const [hasLostCuts, setHasLostCuts] = useState(false);
  const review = useReview();
  const storyOfFile = {
    languageCode: story.languageCode,
    isPoetry: story.categorySlug === 'poetry',
  };
  const file = useManuscriptFile(storyOfFile, (read) => {
    setManuscript(read);
    review.start(read.chapters);
    setHasLostCuts(false);
    setStep(importSteps.review);
  });
  const saving = useSaveChapters(story.slug, (count) => {
    void navigate(`/write/s/${story.slug}/chapters`, { state: importedState(count) });
  });
  // Nothing is kept until it is saved, so a reload asks first.
  const savedCount = saving.savedIds.size;
  useUnsavedWarning(step !== importSteps.choose && savedCount < review.kept.length);

  return {
    step,
    manuscript,
    file,
    review,
    saving,
    /** Step 2 → 3: only when every chapter can be saved. */
    save: () => {
      if (!review.check()) return;
      setStep(importSteps.save);
      saving.save(review.kept);
    },
    /** Step 3, after it stopped: the chapters that are left. */
    saveRest: () => saving.save(review.kept),
    /** Step 3, after the database refused a chapter: leaves it out and saves the others (S1-E3-39). */
    saveWithout: (chapterId: string) => {
      review.leaveOut(chapterId);
      saving.save(review.kept.filter(({ id }) => id !== chapterId));
    },
    /** A PDF only: reads its chapters the other way, with lines kept or joined. */
    switchLines: () => {
      if (manuscript?.pdf === undefined) return;
      const { keepsLines, otherChapters } = manuscript.pdf;
      const [chapters, wasCut] = withChanges(otherChapters, manuscript.chapters, review.chapters);
      review.start(chapters);
      setManuscript({
        ...manuscript,
        chapters,
        pdf: { keepsLines: !keepsLines, otherChapters: manuscript.chapters },
      });
      setHasLostCuts(wasCut);
    },
    hasLostCuts,
    /** Step 2 → 1. */
    chooseAnother: () => setStep(importSteps.choose),
  };
}

/** What useManuscriptImport() gives back. */
export type ManuscriptImport = ReturnType<typeof useManuscriptImport>;
